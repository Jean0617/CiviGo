-- Devuelve quién creó una incidencia (nombre y correo) para admin y entidad.
--
-- - admin:   puede consultar cualquier incidencia.
-- - entity:  solo las incidencias asignadas a su entidad.
-- - citizen: no autorizado.
--
-- SECURITY DEFINER porque lee auth.users; la validación de rol va dentro de la función.
create or replace function public.get_incident_author(p_incident_id integer)
returns json
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_role            text;
  v_entity_id       integer;
  v_author_id       uuid;
  v_incident_entity integer;
begin

  select raw_user_meta_data->>'role',
         (raw_user_meta_data->>'entity_id')::integer
    into v_role, v_entity_id
    from auth.users
   where id = auth.uid();

  if v_role is distinct from 'admin' and v_role is distinct from 'entity' then
    raise exception 'No autorizado';
  end if;

  select user_id, designated_entity_id
    into v_author_id, v_incident_entity
    from public.incidencias
   where id = p_incident_id;

  if not found then
    return null;
  end if;

  if v_role = 'entity' and v_incident_entity is distinct from v_entity_id then
    raise exception 'No autorizado';
  end if;

  return (
    select json_build_object(
             'name',  coalesce(nullif(u.raw_user_meta_data->>'name', ''), 'Sin nombre'),
             'email', u.email
           )
      from auth.users u
     where u.id = v_author_id
  );

end;
$$;

revoke all on function public.get_incident_author(integer) from public, anon;
grant execute on function public.get_incident_author(integer) to authenticated;
