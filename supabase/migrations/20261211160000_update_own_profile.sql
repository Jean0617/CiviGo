-- Edición del propio perfil (ciudadano).
-- Ejecutar en el SQL Editor de Supabase.
--
-- La app lee el nombre desde auth.identities.identity_data, que NO se actualiza
-- con auth.updateUser(); por eso se sincroniza aquí. Solo toca el nombre del
-- usuario autenticado: el rol y la entidad nunca se modifican desde esta función.
create or replace function public.update_own_profile(p_name text)
returns boolean
language plpgsql
security definer
set search_path = public, auth
as $$
begin

  if auth.uid() is null then
    raise exception 'No autorizado';
  end if;

  if p_name is null or length(trim(p_name)) = 0 then
    raise exception 'El nombre es obligatorio';
  end if;

  update auth.users
     set raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb)
                              || jsonb_build_object('name', trim(p_name)),
         updated_at = now()
   where id = auth.uid();

  update auth.identities
     set identity_data = coalesce(identity_data, '{}'::jsonb)
                         || jsonb_build_object('name', trim(p_name)),
         updated_at = now()
   where user_id = auth.uid();

  return true;

end;
$$;

revoke all on function public.update_own_profile(text) from public, anon;
grant execute on function public.update_own_profile(text) to authenticated;
