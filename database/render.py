"""Render the review reference and rollback from local snapshots only."""
import json
from pathlib import Path
base=Path(__file__).parent
docs=base.parent/'docs/database'
def rows(n):return json.loads((docs/(n+'.json')).read_text(encoding='utf8'))
lines=['# MAIN D’OR · Live database reference','', 'Snapshot for `cizvigmaxcycxqfdrcoi`. This is the pre-migration state. All 11 tables use RLS. See [review and release conditions](README.md).']
for t in sorted(set(x['tbl'] for x in rows('columns'))):
 lines.extend(['','## '+t,'','| Column | Type | Nullable | Default or identity |','|---|---|---|---|'])
 for x in rows('columns'):
  if x['tbl']==t:
   d=x['def'] or {'a':'identity always','d':'identity by default','':'—'}[x['ident']]
   lines.append(f"| {x['col']} | {x['typ']} | {'no' if x['nn'] else 'yes'} | {d} |")
 lines+=['','```sql']+[x['def'] for x in rows('constraints') if x['tbl']==t]+['```','','Application grants before RLS','']
 for x in rows('grants'):
  if x['tbl']==t and x['grantee'] in ('anon','authenticated','PUBLIC'):
   lines.append('- {grantee} · {col} · {priv}'.format(**x))
 lines+=['','Policies','']+['- {cmd} · {roles} · {policyname}'.format(**x) for x in rows('policies') if x['tablename']==t]
lines+=['','## Functions and execution ACLs','', 'Full SQL and owners are in [functions.json](functions.json). PostgreSQL X means EXECUTE.','','```']+[x['sig']+' '+x['acl'] for x in rows('functions')]+['```']
(docs/'contract.md').write_text('\n'.join(lines)+'\n',encoding='utf8')
sql=['''-- Full 003 -> 001 reversal only after disabling clients and draining writes.
-- Keep the private bucket and blobs for recovery. Remove via Storage API only
-- after separate approval. Abort before losing any bound avatar reference.
begin;
set local lock_timeout='5s';
lock table public.profile in access exclusive mode;
do $$begin
 if exists(select from public.profile where avatar_path is not null) then
 raise exception 'Archive and reconcile avatar bindings before rollback'; end if;
end$$;
drop policy avatar_owner on storage.objects;
drop policy avatar_self on public.profile;
drop trigger avatar_binding on public.profile;
drop trigger product_binding on public.produit;
drop trigger logo_binding on public.boutique;
drop trigger cover_binding on public.boutique;
drop function public.validate_image_binding();
alter table public.profile drop column avatar_path;
drop function public.annuler_ma_commande(bigint);
drop function public.modifier_mon_nom(text);
alter table public.boutique drop constraint boutique_artisan_role, drop column required_role, drop constraint boutique_artisan_id_key;
alter table public.profile drop constraint profile_id_role_key, alter role drop not null;''']
for x in rows('policies'):
 if x['policyname'] in ('main_dor_catalogue_boutiques','main_dor_catalogue_produits','Everyone can view approved shop products'):
  sql.append('alter policy "{policyname}" on {schemaname}.{tablename} using ({qual});'.format(**x))
sql+=[x['def'].replace('\r','')+';' for x in rows('functions') if x['proname']=='restaurer_stock_commande_annulee']
sql+=['commit;']
(base/'rollback.sql').write_text('\n'.join(sql)+'\n',encoding='utf8')
