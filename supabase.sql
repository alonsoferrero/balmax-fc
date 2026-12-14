-- BALMAX FC: datos compartidos. Todos pueden LEER; solo quien sabe la clave del equipo puede ESCRIBIR.
create table public.kv (key text primary key, value jsonb not null, updated_at timestamptz not null default now());
alter table public.kv enable row level security;
create policy "lectura publica" on public.kv for select to anon using (true);
grant select on public.kv to anon;

-- La clave vive en una tabla sin permisos para nadie desde la web.
create table public.secreto (pin text not null);
alter table public.secreto enable row level security;
revoke all on public.secreto from anon, authenticated;
insert into public.secreto values ('CAMBIA-ESTA-CLAVE');   -- <<< pon aquí tu clave (mínimo 8 caracteres)

create function public.bal_write(p_pin text, p_key text, p_value jsonb) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.secreto where pin = p_pin) then
    perform pg_sleep(1);
    raise exception 'clave incorrecta' using errcode = '28000';
  end if;
  if length(p_key) > 80 or pg_column_size(p_value) > 200000 then raise exception 'dato demasiado grande'; end if;
  if p_value is null or p_value = 'null'::jsonb then delete from public.kv where key = p_key;
  else insert into public.kv(key, value) values (p_key, p_value)
       on conflict (key) do update set value = excluded.value, updated_at = now();
  end if;
end $$;
grant execute on function public.bal_write(text, text, jsonb) to anon;
