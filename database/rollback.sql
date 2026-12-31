-- Full 003 -> 001 reversal only after disabling clients and draining writes.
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
alter table public.profile drop constraint profile_id_role_key, alter role drop not null;
alter policy "main_dor_catalogue_boutiques" on storage.objects using (((bucket_id = 'images-boutiques'::text) AND (name ~ '^[1-9][0-9]*/(logo|couverture)/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'::text) AND (EXISTS ( SELECT 1
   FROM boutique b
  WHERE (((b.id)::text = split_part(objects.name, '/'::text, 1)) AND (b.statut = 'approuvee'::text))))));
alter policy "main_dor_catalogue_produits" on storage.objects using (((bucket_id = 'images-produits'::text) AND (name ~ '^[1-9][0-9]*/[1-9][0-9]*/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\.(jpg|jpeg|png|webp)$'::text) AND (EXISTS ( SELECT 1
   FROM (produit p
     JOIN boutique b ON ((b.id = p.boutique_id)))
  WHERE (((b.id)::text = split_part(objects.name, '/'::text, 1)) AND ((p.id)::text = split_part(objects.name, '/'::text, 2)) AND (b.statut = 'approuvee'::text) AND p.actif)))));
alter policy "Everyone can view approved shop products" on public.produit using ((EXISTS ( SELECT 1
   FROM boutique b
  WHERE ((b.id = produit.boutique_id) AND (b.statut = 'approuvee'::text)))));
CREATE OR REPLACE FUNCTION public.restaurer_stock_commande_annulee()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
    -- Agir uniquement lors d'une annulation
    IF NEW.statut = 'annulee'
       AND OLD.statut IS DISTINCT FROM NEW.statut THEN

        -- Remettre les quantités commandées en stock
        UPDATE public.produit p
        SET stock = p.stock + lc.quantite
        FROM public.ligne_commande lc
        WHERE lc.commande_id = NEW.id
          AND lc.produit_id = p.id;

    END IF;

    RETURN NEW;
END;
$function$
;
commit;
