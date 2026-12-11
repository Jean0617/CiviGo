-- Eliminar una incidencia: solo el administrador.
-- La validación de rol va dentro de la función (SECURITY DEFINER), así no depende
-- de las políticas RLS de la tabla ni de lo que haga la app.
create or replace function public.admin_delete_incident(p_incident_id integer)
returns boolean
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_role text;
begin

  select raw_user_meta_data->>'role'
    into v_role
    from auth.users
   where id = auth.uid();

  if v_role is distinct from 'admin' then
    raise exception 'No autorizado';
  end if;

  delete from public.incidencias where id = p_incident_id;

  return found;

end;
$$;

revoke all on function public.admin_delete_incident(integer) from public, anon;
grant execute on function public.admin_delete_incident(integer) to authenticated;
