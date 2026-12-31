-- Run only in a reviewed transaction before 001. Caller supplies session-local
-- owner_map(shop bigint, previous uuid, replacement uuid)
-- and media_map(kind text, row_id bigint, previous text, replacement text).
-- No default mapping. The signed-off owner and object manifests remain private.
do $$
declare n int;
begin
 lock table public.profile, public.boutique, public.produit in share row exclusive mode;
 if (select count(*) from pg_temp.owner_map)<>3 or
    (select count(distinct replacement) from pg_temp.owner_map)<>3 or
    (select count(distinct shop) from pg_temp.owner_map)<>3
 then raise exception 'Require three distinct approved owner mappings'; end if;
 if exists(select from public.commande where boutique_id in (select shop from pg_temp.owner_map))
 or exists(select from public.produit p join pg_temp.owner_map m on m.shop=p.boutique_id
 where exists(select from public.ligne_commande where produit_id=p.id)
 or exists(select from public.ligne_panier where produit_id=p.id)
 or exists(select from public.avis where produit_id=p.id))
 then raise exception 'Recheck dependent records'; end if;
 update public.boutique b set artisan_id=m.replacement from pg_temp.owner_map m
 join public.profile p on p.id=m.replacement and p.role='artisan'
 join public.profile old_owner on old_owner.id=m.previous and old_owner.role in ('client','admin')
 where b.id=m.shop and b.artisan_id=m.previous and b.statut='approuvee'
 and not exists(select from public.boutique used where used.artisan_id=m.replacement);
 get diagnostics n=row_count;
 if n<>3 then raise exception 'Owner mapping conflict'; end if;
 if (select count(*) from pg_temp.media_map)<>7 or
 (select count(distinct (kind,row_id)) from pg_temp.media_map)<>7 then raise exception 'Require seven approved bindings'; end if;
 update public.produit p set image_url=m.replacement from pg_temp.media_map m
 where m.kind='product' and p.id=m.row_id and p.image_url=m.previous
 and m.replacement ~ ('^'||p.boutique_id||'/'||p.id||'/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.](jpg|jpeg|png|webp)$')
 and exists(select from storage.objects where bucket_id='images-produits' and name=m.replacement);
 get diagnostics n=row_count;
 if n<>4 then raise exception 'Product binding conflict'; end if;
 update public.boutique b set image_url=m.replacement from pg_temp.media_map m
 where m.kind='cover' and b.id=m.row_id and b.image_url=m.previous
 and m.replacement ~ ('^'||b.id||'/couverture/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}[.](jpg|jpeg|png|webp)$')
 and exists(select from storage.objects where bucket_id='images-boutiques' and name=m.replacement);
 get diagnostics n=row_count;
 if n<>3 then raise exception 'Cover binding conflict'; end if;
end$$;
