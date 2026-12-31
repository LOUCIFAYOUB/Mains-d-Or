-- Pre-correction only. No row identifiers, paths or personal fields are returned.
select now() as checked_at,
 current_setting('transaction_read_only')='on' as read_only,
 to_regclass('supabase_migrations.schema_migrations') is null as no_history,
 not row_security_active('storage.objects') and not row_security_active('public.boutique') as unfiltered,
 (select count(*)=0 from storage.objects) as empty_storage,
 (select count(*)=1 from public.profile where role='admin') as one_admin,
 (select count(*)=0 from public.profile where role is null) as roles_present,
 (select count(*)=3 and count(distinct b.artisan_id)=3
   and count(*) filter(where p.role='client')=2 and count(*) filter(where p.role='admin')=1
   and count(*) filter(where b.statut='approuvee')=3
   and count(*) filter(where b.image_url ~* '^https?://')=3 and count(b.logo_url)=0
   from public.boutique b left join public.profile p on p.id=b.artisan_id) as demo_owners_and_covers,
 (select count(*)=4 and count(distinct categorie_id)=3
   and count(*) filter(where image_url ~* '^https?://')=4 from public.produit) as products_and_images,
 (select count(*)=4 from public.categorie) as categories,
 not exists(select from public.commande) and not exists(select from public.ligne_commande)
   and not exists(select from public.ligne_panier) and not exists(select from public.avis) as dependencies_clear,
 (select count(*)=1 from pg_trigger where tgrelid='public.commande'::regclass
   and tgfoid='public.restaurer_stock_commande_annulee()'::regprocedure
   and tgenabled in ('O','A')) as one_stock_trigger,
 not exists(select from pg_trigger where tgenabled='D' and not tgisinternal
   and tgfoid in(select oid from pg_proc where pronamespace='public'::regnamespace)) as triggers_enabled,
 not exists(select from pg_constraint where connamespace='public'::regnamespace and not convalidated) as validated;
