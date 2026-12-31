"""Restricted to MainDorExam's own local socket, Linux CLI project and localhost."""
import os, subprocess as sp, json, secrets, uuid, time, sys, getpass, urllib.request as web, urllib.error as err
from pathlib import Path
base=Path(__file__).resolve().parents[1]
if os.getenv('DOCKER_HOST')!='unix:///run/exam.sock' or Path.cwd()!=Path('/root/exam'):
 raise SystemExit('Run only in MainDorExam /root/exam')
def output(*args):
 return sp.check_output(args,stderr=sp.DEVNULL,text=True).strip()
if output('docker','info','--format','{{.DockerRootDir}}')!='/var/lib/exam-docker':raise SystemExit('Wrong engine')
db='supabase_db_exam'
def sql(q):
 r=sp.run(['docker','exec','-i',db,'psql','-U','postgres','-d','postgres','-XqAt','-v','ON_ERROR_STOP=1'],input=q,text=True,capture_output=True)
 if r.returncode:
  print('SQL failure',r.stderr.splitlines()[0].split('DETAIL:')[0][:120])
  raise SystemExit(1)
 return r.stdout.strip()
def install():
 if sql("select to_regclass('public.profile') is not null")!='f':raise SystemExit('Existing baseline, no changes')
 ns={'__file__':str(base/'test.py')}
 exec((base/'test.py').read_text().split('def run(sql')[0],ns)
 statements=list(ns['baseline']())[1:]
 split=next(i for i,s in enumerate(statements) if s.startswith('CREATE OR REPLACE FUNCTION'))
 statements.insert(split,'revoke all on all tables in schema public from anon,authenticated,public;')
 statements=[s.replace(' from public;', ' from public,anon,authenticated;') if s.startswith('revoke execute') else s for s in statements]
 sql('begin;\n'+'\n'.join(statements)+"""
 insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 select id,id,false,5242880,array['image/jpeg','image/png','image/webp']
 from (values('images-produits'),('images-boutiques')) b(id);
 commit;""")
 for p in sorted((base/'proposals').glob('*.sql')):
  sql(p.read_text())
  print(p.name,'OK',flush=True)
 sql("notify pgrst,'reload schema';")
 time.sleep(2)
if '--install' in sys.argv:install()
status=json.loads(output('supabase','status','-o','json'))
url=status['API_URL']
if url not in ('http://127.0.0.1:54321','http://localhost:54321'):raise SystemExit('Unexpected endpoint')
key=status.get('ANON_KEY') or status['PUBLISHABLE_KEY']
def api(route,data=None,user=None,method=None,expect=None):
 headers={'apikey':key,'Content-Type':'application/json','Prefer':'return=representation'}
 if user: headers['Authorization']='Bearer '+user
 if isinstance(data,bytes):headers['Content-Type']='image/png'
 elif data is not None:data=json.dumps(data).encode()
 try:
  with web.urlopen(web.Request(url+route,data,headers,method=method),timeout=15) as r:
   body=r.read()
   if expect:raise AssertionError('expected rejection')
   return json.loads(body) if body else None
 except err.HTTPError as e:
  if expect and e.code in expect:return
  print('HTTP failure',route.split('?')[0].split('/')[:4],e.code)
  raise SystemExit(1)
def rpc(t,name,**params):return api('/rest/v1/rpc/'+name,params,t)
def insert(t,table,**params):return api('/rest/v1/'+table,params,t)[0]['id']
tag=uuid.uuid4().hex[:10]
def register(label):
 email=label+'-'+tag+'@example.test'
 password=secrets.token_urlsafe(24)
 if '--interactive' in sys.argv:
  if not sys.stdin.isatty():raise SystemExit('Interactive terminal required')
  print('Local demo address:',email)
  password=getpass.getpass('New local-only password (12+ characters): ')
  if len(password)<12:raise SystemExit('Use a longer password')
 body={'email':email,'password':password}
 a=api('/auth/v1/signup',dict(body,data={'nom':label}))
 a=api('/auth/v1/token?grant_type=password',body)
 return a['access_token'],a['user']['id'],email
buyer,uid,email=register('buyer')
owner,aid,_=register('maker')
admin,mid,_=register('moderator')
sql("update public.profile set role='admin' where id='"+str(uuid.UUID(mid))+"'")
print('Local Auth registration and login OK',flush=True)
if '--interactive' in sys.argv:
 register('convert')
api('/auth/v1/recover',{'email':email})
for attempt in range(15):
 messages=json.load(web.urlopen('http://127.0.0.1:54324/api/v1/messages',timeout=5))
 if any(any(to.get('Address')==email for to in m.get('To',[])) for m in messages['messages']):break
 time.sleep(1)
else:raise SystemExit('No local recovery email')
print('Recovery email reached local Mailpit',flush=True)
rpc(buyer,'modifier_mon_nom',p_nom='Demo Buyer')
rpc(owner,'devenir_artisan')
shop=insert(owner,'boutique',artisan_id=aid,nom='Atelier '+tag,ville='Fes')
assert not api('/rest/v1/boutique?select=id&id=eq.'+str(shop))
rpc(admin,'traiter_boutique',p_boutique_id=shop,p_statut='approuvee')
cat=int(sql("insert into public.categorie(nom) values ('Ceramique "+tag+"') returning id"))
product=insert(owner,'produit',boutique_id=shop,categorie_id=cat,nom='Bol bleu',prix=42,stock=5)
def patch(t,table,i,**fields):
 return api('/rest/v1/'+table+'?id=eq.'+str(i),fields,t,'PATCH')
def guest():
 return api('/rest/v1/produit?select=id,stock,image_url,boutique!inner(statut)&id=eq.'+str(product)+'&nom=ilike.*bleu*&categorie_id=eq.'+str(cat))
assert len(guest())==1
assert patch(owner,'boutique',shop,description='Atelier de poterie')
assert patch(owner,'produit',product,description='Ceramique peinte')
patch(owner,'produit',product,actif=False)
assert guest()==[]
patch(owner,'produit',product,actif=True)
print('PostgREST guest filter and deactivation OK',flush=True)
from samples import png
def media(t,bucket,prefix,table,i,col,public):
 path=prefix+'/'+str(uuid.uuid4())+'.png'
 obj=bucket+'/'+path
 api('/storage/v1/object/'+obj,png(1),t)
 if public:
  api('/storage/v1/object/sign/'+obj,{'expiresIn':60},expect=(400,403,404))
 assert patch(t,table,i,**{col:path})
 signed=api('/storage/v1/object/sign/'+obj,{'expiresIn':60},None if public else t)
 assert web.urlopen(url+'/storage/v1'+signed['signedURL'],timeout=10).read()==png(1)
 if not public:
  api('/storage/v1/object/sign/'+obj,{'expiresIn':60},owner,expect=(400,403,404))
 return path
media(owner,'images-produits',f'{shop}/{product}','produit',product,'image_url',True)
media(owner,'images-boutiques',f'{shop}/couverture','boutique',shop,'image_url',True)
old=media(buyer,'avatars',uid,'profile',uid,'avatar_path',False)
media(buyer,'avatars',uid,'profile',uid,'avatar_path',False)
api('/storage/v1/object/avatars',{'prefixes':[old]},buyer,'DELETE')
api('/storage/v1/object/sign/avatars/'+old,{'expiresIn':60},buyer,expect=(400,403,404))
print('Storage guest signing, owner avatar and foreign denial OK',flush=True)
address=insert(buyer,'adresse',client_id=uid,nom_destinataire='Demo',libelle='Home',rue='Rue Demo',ville='Fes',telephone='0600000000')
def checkout():
 rpc(buyer,'ajouter_au_panier',p_produit_id=product,p_quantite=2)
 rpc(buyer,'valider_panier',p_adresse_id=address)
 return api('/rest/v1/commande?select=id&order=id.desc&limit=1',user=buyer)[0]['id']
order=checkout()
assert guest()[0]['stock']==3
rpc(buyer,'annuler_ma_commande',p_commande_id=order)
api('/rest/v1/rpc/annuler_ma_commande',{'p_commande_id':order},buyer,expect=(400,))
assert guest()[0]['stock']==5
order=checkout()
for state in ['confirmee','en_preparation','expediee','livree']:
 rpc(owner,'changer_statut_commande',p_commande_id=order,p_nouveau_statut=state)
insert(buyer,'avis',client_id=uid,produit_id=product,note=5,commentaire='Excellent')
notice=api('/rest/v1/notification?select=id&limit=1',user=buyer)[0]['id']
assert patch(buyer,'notification',notice,est_lue=True)
assert len(api('/rest/v1/commande?select=id&boutique_id=eq.'+str(shop),user=owner))==2
patch(owner,'produit',product,actif=False)
assert guest()==[]
assert api('/rest/v1/ligne_commande?select=id&commande_id=eq.'+str(order),user=buyer)
patch(owner,'produit',product,actif=True)
print('Local checkout, cancellation, delivery, review, notifications and dashboard count OK')
