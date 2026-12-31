begin;
set local lock_timeout='5s';
lock table public.profile, public.boutique in share row exclusive mode;
do $$begin
 if exists(select from public.profile where role is null)
 or exists(select from public.boutique b left join public.profile p on p.id=b.artisan_id where p.role is distinct from 'artisan')
 or exists(select from public.boutique group by artisan_id having count(*)>1)
 then raise exception 'Resolve profile and boutique exceptions with team approval first'; end if;
end$$;
alter table public.profile alter role set default 'client', alter role set not null,
 add unique(id,role);
-- Composite FK protects both directions, including concurrent profile role changes.
alter table public.boutique add unique(artisan_id),
 add column required_role text generated always as ('artisan'::text) stored,
 add constraint boutique_artisan_role foreign key(artisan_id,required_role) references public.profile(id,role);
alter policy "Everyone can view approved shop products" on public.produit
 using (actif is true and exists(select from public.boutique b where b.id=produit.boutique_id and b.statut='approuvee'));
create function public.modifier_mon_nom(p_nom text) returns void language plpgsql security definer set search_path='' as $$
begin
 if p_nom is null or p_nom !~ '[^[:space:]]' then raise exception 'Nom invalide' using errcode='22023'; end if;
 update public.profile set nom=btrim(p_nom) where id=auth.uid();
 if not found then raise insufficient_privilege; end if;
end$$;
revoke all on function public.modifier_mon_nom(text) from public,anon,authenticated;
grant execute on function public.modifier_mon_nom(text) to authenticated;
commit;
