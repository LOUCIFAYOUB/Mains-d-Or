begin;
set local lock_timeout='5s';
lock table public.commande in share row exclusive mode;
do $$begin
 if (select count(*) from pg_trigger where tgrelid='public.commande'::regclass
 and tgfoid='public.restaurer_stock_commande_annulee()'::regprocedure and tgenabled in ('O','A')) <> 1
 then raise exception 'Expected exactly one active stock trigger'; end if;
 if not exists(select from pg_trigger where tgrelid='public.commande'::regclass
 and tgfoid='public.restaurer_stock_commande_annulee()'::regprocedure and tgenabled in ('O','A')
 and tgname='restauration_stock_annulation') then raise exception 'Missing stock trigger'; end if;
end$$;
-- Multiple historical lines can reference one product. Restore their sum once.
create or replace function public.restaurer_stock_commande_annulee() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 if new.statut='annulee' and old.statut is distinct from new.statut then
  perform p.id from public.produit p where exists(select from public.ligne_commande l
    where l.commande_id=new.id and l.produit_id=p.id) order by p.id for update;
  update public.produit p set stock=p.stock+l.qty
  from (select produit_id,sum(quantite) qty from public.ligne_commande
        where commande_id=new.id group by produit_id) l where p.id=l.produit_id;
 end if;
 return new;
end$$;
create function public.annuler_ma_commande(p_commande_id bigint) returns void
language plpgsql security definer set search_path='' as $$
declare s text;
begin
 select statut into s from public.commande where id=p_commande_id and client_id=auth.uid() for update;
 if not found then raise insufficient_privilege; end if;
 if s<>'en_attente' then raise exception 'Transition de statut non autorisée'; end if;
 update public.commande set statut='annulee' where id=p_commande_id;
end$$;
revoke all on function public.annuler_ma_commande(bigint) from public,anon,authenticated;
grant execute on function public.annuler_ma_commande(bigint) to authenticated;
commit;
