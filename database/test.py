"""Run only in a disposable, networkless PostgreSQL container."""
import json, subprocess as sp, time
from pathlib import Path
root=Path(__file__).resolve().parent
def rows(name): return json.loads((root.parent/'docs/database'/f'{name}.json').read_text(encoding='utf8'))
def baseline():
 yield """
 create role anon; create role authenticated; create role service_role;
 create schema auth; create schema storage;
 create table auth.users(id uuid primary key,raw_user_meta_data jsonb);
 create function auth.uid() returns uuid language sql stable as
 $$select nullif(current_setting('test.uid',true),'')::uuid$$;
 create table storage.objects(bucket_id text,name text);
 create table storage.buckets(id text primary key,name text,public boolean,file_size_limit bigint,allowed_mime_types text[]);
 grant usage on schema auth,storage to anon,authenticated;
 grant select on storage.objects to anon,authenticated;
 grant insert,update,delete on storage.objects to authenticated;
 alter table storage.objects enable row level security;
 """
 for t in sorted({x['tbl'] for x in rows('columns')}):
  cols=[]
  for x in rows('columns'):
   if x['tbl']!=t:continue
   c=x['col']+' '+x['typ']
   if x['ident']:c+=' generated '+('always' if x['ident']=='a' else 'by default')+' as identity'
   if x['def']:c+=' default '+x['def']
   if x['nn']:c+=' not null'
   cols.append(c)
  yield f"create table {t}("+','.join(cols)+'); alter table '+t+' enable row level security;'
 constraints=rows('constraints')
 for x in sorted(constraints,key=lambda x:x['def'].startswith('FOREIGN')):
  yield 'alter table {tbl} add constraint {conname} {def};'.format(**x)
 for x in rows('indexes'):
  if not any(' '+c['conname']+' ' in x['indexdef'] for c in constraints):yield x['indexdef']+';'
 for x in rows('functions'):
  yield x['def']+';'
  yield 'revoke execute on function '+x['sig']+' from public;'
  if 'authenticated=X' in x['acl']:yield 'grant execute on function '+x['sig']+' to authenticated;'
 for x in rows('triggers'):yield x['def']+';'
 for x in rows('policies'):
  s='create policy "{policyname}" on {schemaname}.{tablename} for {cmd} to '.format(**x)+x['roles'][1:-1]
  if x['qual']:s+=' using ('+x['qual']+')'
  if x['with_check']:s+=' with check ('+x['with_check']+')'
  yield s+';'
 for x in rows('grants'):
  if x['grantee'] in ('anon','authenticated','PUBLIC'):
   for priv in x['priv'].split(','):
    yield 'grant '+priv+('' if x['col']=='*' else '('+x['col']+')')+' on '+x['tbl']+' to '+x['grantee']+';'
def run(sql,fail=False):
 r=sp.run(cmd,input=sql.encode(),capture_output=True,timeout=180)
 if bool(r.returncode)!=fail:raise RuntimeError(r.stderr.decode(errors='replace')[-1500:])
 return r.stdout.decode().strip()
cid=sp.check_output('docker run -d --rm --network none --tmpfs /var/lib/postgresql/data -e POSTGRES_HOST_AUTH_METHOD=trust postgres:17-alpine'.split(),text=True).strip()
cmd=['docker','exec','-i',cid,'psql','-XqAt','-v','ON_ERROR_STOP=1','-U','postgres']
try:
 for _ in range(45):
  if not sp.call(['docker','exec',cid,'pg_isready','-h','127.0.0.1','-U','postgres'],stdout=sp.DEVNULL):break
  time.sleep(1)
 run('\n'.join(baseline()))
 run("""insert into storage.buckets select id,id,false,5242880,array['image/jpeg','image/png','image/webp']
 from (values ('images-produits'),('images-boutiques')) b(id);""")
 print('baseline OK',flush=True)
 migrations=[p.read_text(encoding='utf8') for p in sorted((root/'proposals').glob('*.sql'))]
 run("insert into auth.users(id) values ('00000000-0000-0000-0000-000000000099');insert into boutique(artisan_id,nom,ville) select id,'bad','x' from profile")
 run(migrations[0],True)
 run("truncate boutique,profile,auth.users restart identity cascade")
 run((root/'preflight.sql').read_text(encoding='utf8'))
 demo=(root/'exam/rehearse.sql').read_text(encoding='utf8')
 correction=(root/'exam/regularize.sql').read_text(encoding='utf8')
 run(demo.replace('-- APPLY_REVIEWED_MAPPING',correction))
 run("truncate boutique,profile,auth.users,categorie,produit restart identity cascade")
 print('3 owners, 7 image links and admin preservation OK')
 run(migrations[0])
 run("create trigger duplicate_restore after update of statut on commande for each row execute function restaurer_stock_commande_annulee()")
 run(migrations[1],True)
 run("drop trigger duplicate_restore on commande")
 run(migrations[1])
 run("""insert into auth.users(id) values ('00000000000000000000000000000099');
 update profile set role='artisan';
 insert into boutique(artisan_id,nom,ville,image_url) select id,'test','test','legacy' from profile;""")
 run(migrations[2],True)
 assert run("select count(*) from storage.buckets")=='2'
 run("update boutique set image_url='1/couverture/00000000-0000-4000-8000-000000000001.png'")
 run(migrations[2],True)
 run("truncate boutique,profile,auth.users restart identity cascade")
 run(migrations[2])
 print('migrations OK',flush=True)
 run((root/'fixtures.sql').read_text(encoding='utf8'))
 print('fixtures OK',flush=True)
 # Hold the winning transaction open until the contender is visibly blocked.
 for order,customer_first in [(2,True),(3,False)]:
  customer=f"set role authenticated; set test.uid='00000000000000000000000000000001';select annuler_ma_commande({order});"
  artisan=f"set role authenticated; set test.uid='00000000000000000000000000000002';select changer_statut_commande({order},'confirmee');"
  first,second=(customer,artisan) if customer_first else (artisan,customer)
  winner=sp.Popen(cmd,stdin=sp.PIPE,stdout=sp.PIPE,text=True)
  winner.stdin.write("begin;"+first+"select 'ready';\n")
  winner.stdin.flush()
  assert winner.stdout.readline() and winner.stdout.readline().strip()=='ready'
  loser=sp.Popen(cmd,stdin=sp.PIPE,stderr=sp.PIPE,text=True)
  loser.stdin.write("set application_name='contender';"+second+"\n")
  loser.stdin.close()
  for _ in range(15):
   if run("select count(*) from pg_stat_activity where application_name='contender' and wait_event_type='Lock'")=='1':break
   time.sleep(.1)
  else:raise RuntimeError('No lock observed')
  winner.communicate('commit;\n',timeout=90)
  assert winner.returncode==0 and loser.wait(timeout=90)!=0 and 'Transition' in loser.stderr.read()
 assert run('select statut from commande order by id')=='annulee\nannulee\nconfirmee'
 assert run('select stock from produit where id=1')=='8'
 run("set role authenticated;set test.uid='00000000000000000000000000000003';select changer_statut_commande(3,'annulee');")
 assert run('select stock from produit where id=1')=='10'
 print('both lock orders and admin cancellation OK')
 run("""update boutique set statut='approuvee' where id=3;
 set role authenticated;set test.uid='00000000000000000000000000000001';
 select ajouter_au_panier(1,2);select ajouter_au_panier(50,2);
 reset role;update produit set stock=1 where id=50;""")
 buyer="set role authenticated;set test.uid='00000000000000000000000000000001';"
 run(buyer+"select valider_panier(1)",True)
 assert run('select count(*) from ligne_panier')=='2'
 assert run('select count(*) from commande')=='3'
 run("update produit set stock=3 where id=50;"+buyer+"select valider_panier(1)")
 assert run('select count(distinct boutique_id) from commande where id>3')=='2'
 run(buyer+"select devenir_artisan()",True)
 run(buyer+"select annuler_ma_commande(4);select annuler_ma_commande(5);select devenir_artisan();")
 assert run(buyer+'select count(*) from commande')=='5'
 assert run('select stock from produit where id=50')=='3'
 print('multi-shop checkout, failure atomicity and conversion history OK')
 rollback=(root/'rollback.sql').read_text(encoding='utf8')
 run(rollback,True)
 run("update profile set avatar_path=null")
 run(rollback)
 assert run("select count(*) from commande")=='5'
 print('rollback guard and history OK')
finally:sp.run(['docker','stop','-t','1',cid],check=True)
