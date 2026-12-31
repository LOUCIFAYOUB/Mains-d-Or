-- Review only after team approval. Aggregate counts only, no identifying rows.
begin read only;
select count(*) as missing_roles from public.profile where role is null;
select count(*) as non_artisan_owners from public.boutique b left join public.profile p on p.id=b.artisan_id where p.role is distinct from 'artisan';
select count(*) as duplicate_owner_groups from
 (select artisan_id from public.boutique group by artisan_id having count(*)>1) d;
with bindings(bucket,prefix,path) as (
 select 'images-produits',boutique_id||'/'||id||'/',image_url from public.produit
 union all select 'images-boutiques',id||'/logo/',logo_url from public.boutique
 union all select 'images-boutiques',id||'/couverture/',image_url from public.boutique
)
select count(*) as incompatible_bindings from bindings b where path is not null and
 (path !~ ('^'||prefix||'[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.](jpg|jpeg|png|webp)$')
 or not exists(select from storage.objects o where o.bucket_id=b.bucket and o.name=b.path));
select count(*) as existing_avatar_buckets from storage.buckets where id='avatars';
rollback;
