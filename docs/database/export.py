import json,subprocess
p=subprocess.Popen(['codex.exe','app-server'],stdin=-1,stdout=-1,stderr=subprocess.DEVNULL,text=True,encoding='utf8')
def rpc(i,m,a):
 p.stdin.write(json.dumps(dict(id=i,method=m,params=a))+'\n');p.stdin.flush()
 for l in p.stdout:
  r=json.loads(l)
  if r.get('id')==i:
   if 'error' in r:print(str(r['error'])[:250]);quit()
   return r['result']
rpc(1,'initialize',dict(clientInfo=dict(name='local_metadata',version='1.0'),capabilities=dict(experimentalApi=True)))
p.stdin.write('{"method":"initialized"}\n');p.stdin.flush()
t=rpc(2,'thread/start',dict(ephemeral=True,approvalPolicy='never',sandbox='read-only'))['thread']['id']
def query(i,q):
 r=rpc(i,'mcpServer/tool/call',dict(threadId=t,server='main-d-or',tool='execute_sql',arguments=dict(query=q)))
 import re
 s=r['content'][0]['text']
 if r.get('isError'): raise RuntimeError('Metadata unavailable: '+str(i))
 s=json.loads(s)['result']
 return json.loads(s.split('>\n',1)[1].split('\n</')[0])
from pathlib import Path
import re
out=Path(__file__).parent
config=json.loads(subprocess.check_output(['codex.exe','mcp','get','main-d-or','--json']))
assert config['transport']['url']=='https://mcp.supabase.com/mcp?project_ref=cizvigmaxcycxqfdrcoi&read_only=true&features=database'
queries={
'columns':"""select c.relname as tbl,a.attname as col,format_type(a.atttypid,a.atttypmod) typ,a.attnotnull nn,a.attidentity ident,pg_get_expr(d.adbin,d.adrelid) def,c.relrowsecurity rls,c.relforcerowsecurity forced from pg_class c join pg_attribute a on a.attrelid=c.oid left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum where c.relnamespace='public'::regnamespace and c.relkind='r' and a.attnum>0 and not a.attisdropped order by 1,a.attnum""",
'constraints':"select conrelid::regclass::text tbl,conname,pg_get_constraintdef(oid) def from pg_constraint where connamespace='public'::regnamespace and conrelid<>0 order by 1,2",
'indexes':"select indexdef from pg_indexes where schemaname='public' order by indexname",
'policies':"select * from pg_policies where schemaname in ('public','storage') order by tablename,policyname",
'triggers':"select pg_get_triggerdef(oid) def from pg_trigger where not tgisinternal and (tgrelid in(select oid from pg_class where relnamespace='public'::regnamespace) or tgfoid in(select oid from pg_proc where pronamespace='public'::regnamespace)) order by 1",
'buckets':"select id,public,file_size_limit,allowed_mime_types from storage.buckets order by id",
'functions':"select proname,oid::regprocedure::text sig,pg_get_functiondef(oid) def,pg_get_userbyid(proowner) owner,coalesce(proacl,acldefault('f',proowner))::text acl from pg_proc where pronamespace='public'::regnamespace and prokind='f' order by 2",
'grants':"""select c.relname tbl,coalesce(a.attname::text,'*') col,coalesce(r.rolname,'PUBLIC') grantee,string_agg(x.privilege_type,',' order by x.privilege_type) priv,x.is_grantable from pg_class c left join lateral (select attname,attacl from pg_attribute where attrelid=c.oid and attacl is not null union all select null,c.relacl) a on true cross join lateral aclexplode(a.attacl) x left join pg_roles r on r.oid=x.grantee where c.relnamespace='public'::regnamespace and c.relkind='r' group by 1,2,3,5 order by 1,2,3""",
'enums':"select typname,enumlabel from pg_type join pg_enum on enumtypid=pg_type.oid where typnamespace='public'::regnamespace order by 1,enumsortorder",
'auth':"select current_setting('app.settings.disable_signup',true) disable_signup,current_setting('app.settings.mailer_autoconfirm',true) mailer_autoconfirm"
}
for i,(name,q) in enumerate(queries.items(),3):
 try:
  rows=query(i,q)
  data=json.dumps(rows,ensure_ascii=False,indent=2)
  if re.search(r'eyJ[\w-]{15,}\.|postgres(?:ql)?://|sb_secret_|https?://[^/]+@',data):raise ValueError('unsafe')
  (out/(name+'.json')).write_text(data+'\n',encoding='utf8')
  print(name,len(rows),flush=True)
 except Exception as e: print(name,type(e).__name__,flush=True)
p.terminate()
