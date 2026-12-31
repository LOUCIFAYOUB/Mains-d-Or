-- Run through the intended deployment identity, never a forced reader.
-- No DDL, history edits, grants, data writes or role changes.
begin read only;
select current_setting('transaction_read_only') as read_only,
 current_user as effective_role,
 has_database_privilege(current_user,current_database(),'CREATE') as can_create_schema,
 has_schema_privilege(current_user,'public','CREATE') as can_create_functions,
 has_table_privilege(current_user,'storage.buckets','INSERT') as can_create_bucket,
 has_table_privilege(current_user,'storage.objects','SELECT') as can_check_objects,
 (select bool_and(pg_has_role(current_user,relowner,'USAGE')) from pg_class
   where oid in ('public.profile'::regclass,'public.boutique'::regclass,
                 'public.commande'::regclass,'public.produit'::regclass)) as owns_tables,
 (select pg_has_role(current_user,relowner,'USAGE') from pg_class
   where oid='storage.objects'::regclass) as inherits_storage_owner,
 coalesce((nullif(current_setting('supautils.policy_grants',true),'')::jsonb
   -> current_user::text) ? 'storage.objects',false) as delegated_storage_policy_management,
 (select pg_has_role(current_user,proowner,'USAGE') from pg_proc
   where oid='public.restaurer_stock_commande_annulee()'::regprocedure) as owns_stock_function;
rollback;
