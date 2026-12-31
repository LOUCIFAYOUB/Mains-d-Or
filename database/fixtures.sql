insert into auth.users(id) select lpad(i::text,32,'0')::uuid from generate_series(1,5) i;
update profile set role='admin' where id='00000000000000000000000000000003';
insert into categorie(nom) values('test');
set role authenticated;
set test.uid='00000000000000000000000000000002';
select devenir_artisan();
insert into boutique(artisan_id,nom,ville) values(auth.uid(),'test','test');
do $$begin
 begin insert into boutique(artisan_id,nom,ville) values(auth.uid(),'duplicate','test');raise exception 'duplicate';exception when unique_violation then null;end;
end$$;
reset role;
update boutique set statut='approuvee';
set role authenticated;
set test.uid='00000000000000000000000000000005';
select devenir_artisan();
insert into boutique(artisan_id,nom,ville) values(auth.uid(),'second','test');
set test.uid='00000000000000000000000000000003';
select traiter_boutique(3,'approuvee');
reset role;
insert into produit(id,boutique_id,categorie_id,nom,prix,stock) values(50,3,1,'second',5,3);
update boutique set statut='refusee' where id=3;
set test.uid='00000000000000000000000000000002';
do $$begin
 begin update profile set role='client' where role='artisan';raise exception 'demotion';exception when foreign_key_violation then null;end;
 begin update profile set role=null;raise exception 'null role';exception when not_null_violation then null;end;
end$$;
set role authenticated;
insert into produit(boutique_id,categorie_id,nom,prix,stock,actif) values(1,1,'a',10,10,true),(1,1,'b',20,4,false);
update boutique set ville='edited';
update produit set prix=12 where id=1;
do $$begin
 assert (select count(*)=2 from produit);
 update produit set actif=true where id=2;
 assert (select count(*)=2 from produit where actif);
 update produit set actif=false where id=2;
 begin update produit set image_url='https://invalid';raise exception 'bad path';exception when check_violation then null;end;
end$$;
insert into storage.objects values('images-produits','1/1/00000000-0000-4000-8000-000000000001.jpg');
update produit set image_url='1/1/00000000-0000-4000-8000-000000000001.jpg' where id=1;
set role anon;
set test.uid='';
do $$begin
 assert (select count(*)=1 from produit);
 assert (select count(*)=1 from storage.objects);
 assert not has_function_privilege('annuler_ma_commande(bigint)','EXECUTE');
end$$;
set role authenticated;
set test.uid='00000000000000000000000000000003';
do $$begin assert (select count(*)=3 from produit);end$$;
set test.uid='00000000000000000000000000000001';
select modifier_mon_nom(' Customer ');
insert into storage.objects values('avatars',auth.uid()::text||'/00000000-0000-4000-8000-000000000002.png');
update profile set avatar_path=auth.uid()::text||'/00000000-0000-4000-8000-000000000002.png';
do $$begin
 assert (select nom='Customer' and avatar_path is not null and role='client' from profile);
 begin update profile set role='admin';raise exception 'role grant';exception when insufficient_privilege then null;end;
 assert not has_column_privilege('boutique','statut','UPDATE');
 assert not has_column_privilege('notification','message','UPDATE');
end$$;
insert into adresse(client_id,libelle,nom_destinataire,rue,ville,telephone) values(auth.uid(),'home','test','test','test','0600000000');
update adresse set ville='edited';
select ajouter_au_panier(1,2);
do $$begin
 assert (select count(*)=1 from panier);
 begin perform devenir_artisan();raise exception 'conversion allowed' using errcode='22023';exception when raise_exception then null;end;
end$$;
select valider_panier(1);
do $$begin
 assert (select stock=8 from produit where id=1);
 assert (select montant_total=24 and adresse_livraison->>'ville'='edited' from commande where id=1);
 assert not exists(select from ligne_panier);
end$$;
set test.uid='00000000000000000000000000000004';
do $$begin
 assert not exists(select from storage.objects where bucket_id='avatars');
 begin perform annuler_ma_commande(1);raise exception 'foreign cancel';exception when insufficient_privilege then null;end;
end$$;
set test.uid='00000000000000000000000000000001';
select annuler_ma_commande(1);
do $$begin
 begin perform annuler_ma_commande(1);raise exception 'repeat' using errcode='22023';exception when raise_exception then null;end;
 assert (select stock=10 from produit where id=1);
 assert (select count(*)=1 from ligne_commande);
end$$;
update notification set est_lue=true;
do $$begin assert exists(select from notification where est_lue);end$$;
select ajouter_au_panier(1,2);
select valider_panier(1);
select ajouter_au_panier(1,2);
select valider_panier(1);
