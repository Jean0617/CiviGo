-- Gestión de usuarios por el administrador: editar y eliminar.
-- Ejecutar en el SQL Editor de Supabase (o con `supabase db push`).
--
-- Ambas funciones son SECURITY DEFINER porque modifican auth.users, y validan
-- DENTRO que quien llama sea admin (mismo criterio que update_incident_status:
-- rol en raw_user_meta_data).

-- ---------------------------------------------------------------------------
-- Editar usuario: nombre, rol, entidad y (opcional) contraseña.
-- El correo no se modifica desde aquí.
-- ---------------------------------------------------------------------------
create or replace function public.admin_update_user(
  p_user_id   uuid,
  p_name      text,
  p_role      text,
  p_entity_id integer default null,
  p_password  text    default null
)
returns boolean
language plpgsql
security definer
set search_path = public, auth, extensions
as $$
declare
  v_caller_role text;
  v_meta        jsonb;
begin

  select raw_user_meta_data->>'role'
    into v_caller_role
    from auth.users
   where id = auth.uid();

  if v_caller_role is distinct from 'admin' then
    raise exception 'No autorizado';
  end if;

  if p_role not in ('citizen', 'admin', 'entity') then
    raise exception 'Rol inválido';
  end if;

  if p_role = 'entity' and p_entity_id is null then
    raise exception 'La entidad es obligatoria para el rol entidad';
  end if;

  -- Evita que el admin se quite a sí mismo el acceso
  if p_user_id = auth.uid() and p_role <> 'admin' then
    raise exception 'No puedes quitarte el rol de administrador';
  end if;

  if p_password is not null and length(p_password) < 8 then
    raise exception 'La contraseña debe tener al menos 8 caracteres';
  end if;

  v_meta := jsonb_build_object('name', p_name, 'role', p_role);

  if p_role = 'entity' then
    v_meta := v_meta || jsonb_build_object('entity_id', p_entity_id);
  end if;

  update auth.users
     set raw_user_meta_data = (coalesce(raw_user_meta_data, '{}'::jsonb) - 'entity_id') || v_meta,
         encrypted_password = case
                                when p_password is not null
                                then crypt(p_password, gen_salt('bf'))
                                else encrypted_password
                              end,
         updated_at = now()
   where id = p_user_id;

  if not found then
    return false;
  end if;

  -- La app lee nombre/rol desde identities[0].identityData, así que se mantiene sincronizado
  update auth.identities
     set identity_data = (coalesce(identity_data, '{}'::jsonb) - 'entity_id') || v_meta,
         updated_at = now()
   where user_id = p_user_id;

  return true;

end;
$$;

-- ---------------------------------------------------------------------------
-- Eliminar usuario
-- ---------------------------------------------------------------------------
create or replace function public.admin_delete_user(p_user_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_caller_role text;
begin

  select raw_user_meta_data->>'role'
    into v_caller_role
    from auth.users
   where id = auth.uid();

  if v_caller_role is distinct from 'admin' then
    raise exception 'No autorizado';
  end if;

  if p_user_id = auth.uid() then
    raise exception 'No puedes eliminar tu propio usuario';
  end if;

  delete from auth.users where id = p_user_id;

  return found;

end;
$$;

-- Solo usuarios autenticados pueden invocarlas (la validación de admin va dentro)
revoke all on function public.admin_update_user(uuid, text, text, integer, text) from public, anon;
revoke all on function public.admin_delete_user(uuid) from public, anon;
grant execute on function public.admin_update_user(uuid, text, text, integer, text) to authenticated;
grant execute on function public.admin_delete_user(uuid) to authenticated;
