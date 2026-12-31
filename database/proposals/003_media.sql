begin;
set local lock_timeout='5s';
lock table public.boutique, public.produit in share row exclusive mode;
-- Drain Storage writes for the release window. Never lock managed object tables.
do $$begin
 if (select count(*) from storage.buckets where id in ('images-produits','images-boutiques')
 and not public and file_size_limit=5242880 and cardinality(allowed_mime_types)=3
 and allowed_mime_types @> array['image/jpeg','image/png','image/webp']) <> 2
 then raise exception 'Catalogue bucket configuration differs'; end if;
 if exists (
  with bindings(bucket,prefix,path) as (
   select 'images-produits',boutique_id||'/'||id||'/',image_url from public.produit
   union all select 'images-boutiques',id||'/logo/',logo_url from public.boutique
   union all select 'images-boutiques',id||'/couverture/',image_url from public.boutique
  ) select from bindings b where path is not null and
   (path !~ ('^'||prefix||'[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.](jpg|jpeg|png|webp)$')
    or not exists(select from storage.objects o where o.bucket_id=b.bucket and o.name=b.path))
 ) then raise exception 'Reconcile existing catalogue bindings before changing signing policies'; end if;
end$$;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values ('avatars','avatars',false,5242880,array['image/jpeg','image/png','image/webp']);
alter table public.profile add column avatar_path text;
create policy avatar_owner on storage.objects for all to authenticated
 using(bucket_id='avatars' and split_part(name,'/',1)=auth.uid()::text)
 with check(bucket_id='avatars' and split_part(name,'/',1)=auth.uid()::text
 and name ~ '^[0-9a-f-]+/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$');
grant update(avatar_path) on public.profile to authenticated;
create policy avatar_self on public.profile for update to authenticated
 using(id=auth.uid()) with check(id=auth.uid());
-- Replacement implementation. The former trigger source is absent from both exports.
create function public.validate_image_binding() returns trigger language plpgsql
security definer set search_path='' as $$
declare
 path text; prefix text; bucket text;
 suffix constant text := '[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$';
begin
 path:=to_jsonb(new)->>tg_argv[0];
 if path is null or (tg_op='UPDATE' and path=to_jsonb(old)->>tg_argv[0]) then return new; end if;
 if tg_table_name='profile' then
  prefix:=new.id::text||'/'; bucket:='avatars';
 elsif tg_table_name='produit' then
  prefix:=new.boutique_id::text||'/'||new.id::text||'/'; bucket:='images-produits';
 else
  prefix:=new.id::text||case when tg_argv[0]='logo_url' then '/logo/' else '/couverture/' end;
  bucket:='images-boutiques';
 end if;
 if path !~ ('^'||prefix||suffix) or not exists(
  select from storage.objects where bucket_id=bucket and name=path
 ) then raise exception 'Image invalide' using errcode='23514'; end if;
 return new;
end$$;
revoke all on function public.validate_image_binding() from public,anon,authenticated;
create trigger avatar_binding before insert or update of avatar_path on public.profile
 for each row execute function public.validate_image_binding('avatar_path');
create trigger product_binding before insert or update of image_url on public.produit
 for each row execute function public.validate_image_binding('image_url');
create trigger logo_binding before insert or update of logo_url on public.boutique
 for each row execute function public.validate_image_binding('logo_url');
create trigger cover_binding before insert or update of image_url on public.boutique
 for each row execute function public.validate_image_binding('image_url');
-- Only currently published bindings may be signed by catalogue readers.
alter policy main_dor_catalogue_produits on storage.objects using (
 bucket_id='images-produits' and name ~ '^[1-9][0-9]*/[1-9][0-9]*/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
 and exists(select from public.produit p join public.boutique b on b.id=p.boutique_id
 where p.actif and b.statut='approuvee' and p.image_url=objects.name
 and b.id::text=split_part(objects.name,'/',1) and p.id::text=split_part(objects.name,'/',2)));
alter policy main_dor_catalogue_boutiques on storage.objects using (
 bucket_id='images-boutiques' and name ~ '^[1-9][0-9]*/(logo|couverture)/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'
 and exists(select from public.boutique b where b.statut='approuvee' and b.id::text=split_part(objects.name,'/',1)
 and objects.name=case when split_part(objects.name,'/',2)='logo' then b.logo_url else b.image_url end));
commit;
