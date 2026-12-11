-- Datos para el reporte en Excel.
--
-- - admin:   todas las incidencias.
-- - entity:  solo las asignadas a su entidad (designated_entity_id = entity_id del usuario).
-- - citizen: no autorizado.
--
-- Incluye el autor (nombre y correo). SECURITY DEFINER porque lee auth.users;
-- el alcance por rol se aplica dentro de la función, no en la app.
create or replace function public.get_incidents_report(
  p_from timestamptz default null,   -- inclusive
  p_to   timestamptz default null    -- exclusivo
)
returns json
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_role      text;
  v_entity_id integer;
begin

  select raw_user_meta_data->>'role',
         (raw_user_meta_data->>'entity_id')::integer
    into v_role, v_entity_id
    from auth.users
   where id = auth.uid();

  if v_role is distinct from 'admin' and v_role is distinct from 'entity' then
    raise exception 'No autorizado';
  end if;

  return coalesce((
    select json_agg(r order by r.created_at desc)
      from (
        select i.id,
               i.created_at,
               i.state,
               i.priority,
               i.happens_now,
               i.description,
               i.latitude,
               i.longitude,
               i.incident_image_url,
               i.clasification_id,
               i.designated_entity_id,
               coalesce(nullif(u.raw_user_meta_data->>'name', ''), 'Sin nombre') as author_name,
               u.email as author_email
          from public.incidencias i
          left join auth.users u on u.id = i.user_id
         where (p_from is null or i.created_at >= p_from)
           and (p_to   is null or i.created_at <  p_to)
           and (v_role = 'admin' or i.designated_entity_id = v_entity_id)
      ) r
  ), '[]'::json);

end;
$$;

revoke all on function public.get_incidents_report(timestamptz, timestamptz) from public, anon;
grant execute on function public.get_incidents_report(timestamptz, timestamptz) to authenticated;
