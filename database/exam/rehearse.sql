-- Synthetic data only. Invoked from test.py in a disposable container.
begin;
insert into auth.users(id) select lpad(i::text,32,'0')::uuid from generate_series(1,6) i;
update profile set role='admin' where id=lpad('3',32,'0')::uuid;
update profile set role='artisan' where id::text::varchar > '00000000-0000-0000-0000-000000000003';
insert into categorie(nom) values ('Ceramique'),('Textile'),('Bois');
insert into boutique(artisan_id,nom,ville,statut,image_url)
 select lpad(i::text,32,'0')::uuid,'Atelier '||i,'Fes','approuvee','https://example.invalid/'||i from generate_series(1,3) i;
insert into produit(boutique_id,categorie_id,nom,prix,stock,image_url)
 select 1+(i-1)%3,1+(i-1)%3,'Artisanat '||i,40+i,10,'https://example.invalid/item/'||i from generate_series(1,4) i;
create temp table owner_map on commit drop as select id shop,artisan_id previous,lpad((id+3)::text,32,'0')::uuid replacement from boutique;
create temp table media_map on commit drop as
 select 'product' kind,id row_id,image_url previous,boutique_id||'/'||id||'/'||gen_random_uuid()||'.png' replacement from produit
 union all select 'cover',id,image_url,id||'/couverture/'||gen_random_uuid()||'.png' from boutique;
insert into storage.objects(bucket_id,name) select case kind when 'product' then 'images-produits' else 'images-boutiques' end,replacement from media_map;
-- APPLY_REVIEWED_MAPPING
do $$begin
 assert (select count(*)=3 from boutique b join profile p on p.id=b.artisan_id where p.role='artisan');
 assert (select count(*)=1 from profile where role='admin');
 assert (select count(*)=2 from profile where role='client');
 assert (select count(*)=4 from produit where image_url like '%.png');
 assert (select count(*)=3 from boutique where image_url like '%.png');
 assert (select count(distinct categorie_id)=3 from produit);
end$$;
rollback;
