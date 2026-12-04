-- =====================================================================
-- Simulador de costo por km — tablas, función de guardado y datos iniciales
-- Ejecutar en Supabase → SQL Editor. Se puede volver a correr: no borra
-- ni pisa datos que ya existan.
--
-- No guarda historial: cada vez que se guarda desde la app, los registros
-- se reemplazan por los de pantalla (función simkm_guardar).
-- =====================================================================

-- ---------- Variables del simulador (una sola fila) ----------
create table if not exists public.simkm_parametros (
  id                   smallint primary key default 1 check (id = 1),
  recorrido_mes        numeric not null default 2500  check (recorrido_mes > 0),
  km_litro             numeric not null default 10    check (km_litro > 0),
  seguro_pct           numeric not null default 0.01  check (seguro_pct >= 0),
  patente_pct          numeric not null default 0.001 check (patente_pct >= 0),
  rep_menores_pct      numeric not null default 0.15  check (rep_menores_pct >= 0),
  otras_rep_pct        numeric not null default 0.25  check (otras_rep_pct >= 0),
  valor_residual_pct   numeric not null default 0.7   check (valor_residual_pct >= 0),
  amortizacion_anios   numeric not null default 5     check (amortizacion_anios > 0),
  service_cada_km      numeric not null default 10000 check (service_cada_km > 0),
  cubiertas_cambio_km  numeric not null default 50000 check (cubiertas_cambio_km > 0),
  cubiertas_por_cambio numeric not null default 4     check (cubiertas_por_cambio >= 0),
  actualizado_en       timestamptz not null default now()
);

-- ---------- Precios de referencia: combustibles ----------
create table if not exists public.simkm_combustibles (
  codigo         text primary key,
  nombre         text not null check (length(trim(nombre)) > 0),
  precio_litro   numeric not null check (precio_litro >= 0),
  orden          int not null default 0,
  actualizado_en timestamptz not null default now()
);

-- ---------- Modelos (0 km y últimos años) ----------
create table if not exists public.simkm_modelos (
  id              uuid primary key default gen_random_uuid(),
  modelo          text not null check (length(trim(modelo)) > 0),
  anio            int  not null check (anio between 1990 and 2100),
  combustible     text not null references public.simkm_combustibles(codigo) on update cascade,
  km_litro        numeric check (km_litro is null or km_litro > 0),   -- vacío = usa el general
  precio_vehiculo numeric not null default 0 check (precio_vehiculo >= 0),  -- ACARA
  precio_service  numeric not null default 0 check (precio_service >= 0),
  precio_cubierta numeric not null default 0 check (precio_cubierta >= 0),  -- por unidad
  precio_vtv      numeric not null default 0 check (precio_vtv >= 0),       -- anual
  actualizado_en  timestamptz not null default now(),
  constraint simkm_modelos_modelo_anio_key unique (modelo, anio) deferrable initially deferred
);

-- actualizado_en se mueve solo cuando cambia algo de la fila
create or replace function public.simkm_tocar() returns trigger
language plpgsql set search_path = public as $$
begin new.actualizado_en := now(); return new; end $$;

drop trigger if exists simkm_parametros_tocar on public.simkm_parametros;
create trigger simkm_parametros_tocar before update on public.simkm_parametros
  for each row execute function public.simkm_tocar();
drop trigger if exists simkm_combustibles_tocar on public.simkm_combustibles;
create trigger simkm_combustibles_tocar before update on public.simkm_combustibles
  for each row execute function public.simkm_tocar();
drop trigger if exists simkm_modelos_tocar on public.simkm_modelos;
create trigger simkm_modelos_tocar before update on public.simkm_modelos
  for each row execute function public.simkm_tocar();

-- ---------- Guardado: reemplaza todo en una sola transacción ----------
-- p_parametros: objeto con las variables
-- p_combustibles: [{codigo, nombre, precio_litro, orden}]
-- p_modelos: [{id, modelo, anio, combustible, km_litro, precio_vehiculo, precio_service, precio_cubierta, precio_vtv}]
-- Lo que no viene en las listas se borra. Solo se actualizan las filas que cambiaron.
create or replace function public.simkm_guardar(p_parametros jsonb, p_combustibles jsonb, p_modelos jsonb)
returns timestamptz
language plpgsql security invoker set search_path = public as $$
begin
  if jsonb_typeof(p_combustibles) <> 'array' or jsonb_array_length(p_combustibles) = 0 then
    raise exception 'Tiene que haber al menos un combustible';
  end if;
  if jsonb_typeof(p_modelos) <> 'array' then
    raise exception 'La lista de modelos no es válida';
  end if;

  insert into simkm_parametros as t (id, recorrido_mes, km_litro, seguro_pct, patente_pct, rep_menores_pct,
    otras_rep_pct, valor_residual_pct, amortizacion_anios, service_cada_km, cubiertas_cambio_km, cubiertas_por_cambio)
  select 1, x.recorrido_mes, x.km_litro, x.seguro_pct, x.patente_pct, x.rep_menores_pct,
    x.otras_rep_pct, x.valor_residual_pct, x.amortizacion_anios, x.service_cada_km, x.cubiertas_cambio_km, x.cubiertas_por_cambio
  from jsonb_to_record(p_parametros) as x(recorrido_mes numeric, km_litro numeric, seguro_pct numeric, patente_pct numeric,
    rep_menores_pct numeric, otras_rep_pct numeric, valor_residual_pct numeric, amortizacion_anios numeric,
    service_cada_km numeric, cubiertas_cambio_km numeric, cubiertas_por_cambio numeric)
  on conflict (id) do update set
    recorrido_mes = excluded.recorrido_mes, km_litro = excluded.km_litro, seguro_pct = excluded.seguro_pct,
    patente_pct = excluded.patente_pct, rep_menores_pct = excluded.rep_menores_pct, otras_rep_pct = excluded.otras_rep_pct,
    valor_residual_pct = excluded.valor_residual_pct, amortizacion_anios = excluded.amortizacion_anios,
    service_cada_km = excluded.service_cada_km, cubiertas_cambio_km = excluded.cubiertas_cambio_km,
    cubiertas_por_cambio = excluded.cubiertas_por_cambio
  where (t.recorrido_mes, t.km_litro, t.seguro_pct, t.patente_pct, t.rep_menores_pct, t.otras_rep_pct,
         t.valor_residual_pct, t.amortizacion_anios, t.service_cada_km, t.cubiertas_cambio_km, t.cubiertas_por_cambio)
    is distinct from
        (excluded.recorrido_mes, excluded.km_litro, excluded.seguro_pct, excluded.patente_pct, excluded.rep_menores_pct,
         excluded.otras_rep_pct, excluded.valor_residual_pct, excluded.amortizacion_anios, excluded.service_cada_km,
         excluded.cubiertas_cambio_km, excluded.cubiertas_por_cambio);

  insert into simkm_combustibles as t (codigo, nombre, precio_litro, orden)
  select x.codigo, trim(x.nombre), x.precio_litro, coalesce(x.orden, 0)
  from jsonb_to_recordset(p_combustibles) as x(codigo text, nombre text, precio_litro numeric, orden int)
  on conflict (codigo) do update set nombre = excluded.nombre, precio_litro = excluded.precio_litro, orden = excluded.orden
  where (t.nombre, t.precio_litro, t.orden) is distinct from (excluded.nombre, excluded.precio_litro, excluded.orden);

  delete from simkm_modelos
  where id not in (select (e->>'id')::uuid from jsonb_array_elements(p_modelos) e);

  insert into simkm_modelos as t (id, modelo, anio, combustible, km_litro, precio_vehiculo, precio_service, precio_cubierta, precio_vtv)
  select x.id, trim(x.modelo), x.anio, x.combustible, x.km_litro, x.precio_vehiculo, x.precio_service, x.precio_cubierta, x.precio_vtv
  from jsonb_to_recordset(p_modelos) as x(id uuid, modelo text, anio int, combustible text, km_litro numeric,
    precio_vehiculo numeric, precio_service numeric, precio_cubierta numeric, precio_vtv numeric)
  on conflict (id) do update set
    modelo = excluded.modelo, anio = excluded.anio, combustible = excluded.combustible, km_litro = excluded.km_litro,
    precio_vehiculo = excluded.precio_vehiculo, precio_service = excluded.precio_service,
    precio_cubierta = excluded.precio_cubierta, precio_vtv = excluded.precio_vtv
  where (t.modelo, t.anio, t.combustible, t.km_litro, t.precio_vehiculo, t.precio_service, t.precio_cubierta, t.precio_vtv)
    is distinct from
        (excluded.modelo, excluded.anio, excluded.combustible, excluded.km_litro, excluded.precio_vehiculo,
         excluded.precio_service, excluded.precio_cubierta, excluded.precio_vtv);

  delete from simkm_combustibles
  where codigo not in (select e->>'codigo' from jsonb_array_elements(p_combustibles) e);

  return now();
end $$;

-- ---------- Permisos ----------
-- Las apps del panel no tienen login: la app lee y guarda con la anon key.
-- Si más adelante se agrega login, cambiar "anon, authenticated" por "authenticated".
alter table public.simkm_parametros  enable row level security;
alter table public.simkm_combustibles enable row level security;
alter table public.simkm_modelos     enable row level security;

do $$
declare t text;
begin
  foreach t in array array['simkm_parametros', 'simkm_combustibles', 'simkm_modelos'] loop
    execute format('drop policy if exists %I on public.%I', t || '_leer', t);
    execute format('drop policy if exists %I on public.%I', t || '_escribir', t);
    execute format('create policy %I on public.%I for select to anon, authenticated using (true)', t || '_leer', t);
    execute format('create policy %I on public.%I for all to anon, authenticated using (true) with check (true)', t || '_escribir', t);
    execute format('grant select, insert, update, delete on public.%I to anon, authenticated', t);
  end loop;
end $$;

grant execute on function public.simkm_guardar(jsonb, jsonb, jsonb) to anon, authenticated;

-- ---------- Datos iniciales (planilla Simulador_de_Costo_x_km_2026.xlsx) ----------
insert into public.simkm_parametros (id) values (1) on conflict (id) do nothing;

insert into public.simkm_combustibles (codigo, nombre, precio_litro, orden) values
  ('nafta-super',    'Nafta Súper',    2109, 1),
  ('infinia-diesel', 'Infinia Diésel', 2539, 2)
on conflict (codigo) do nothing;

-- Solo se cargan si la tabla está vacía (después se manejan desde la app).
insert into public.simkm_modelos (modelo, anio, combustible, precio_vehiculo, precio_service, precio_cubierta, precio_vtv)
select * from (values
  ('FIORINO', 2026, 'nafta-super', 34510000, 217000, 175921, 130000),
  ('FIORINO', 2025, 'nafta-super', 21670400, 217000, 175921, 130000),
  ('FIORINO', 2024, 'nafta-super', 18736900, 217000, 175921, 130000),
  ('FIORINO', 2023, 'nafta-super', 17692700, 217000, 175921, 130000),
  ('FIORINO', 2022, 'nafta-super', 16808000, 217000, 175921, 130000),
  ('FIORINO', 2021, 'nafta-super', 15967600, 217000, 175921, 130000),
  ('FORD RANGER DC 4X4', 2026, 'infinia-diesel', 80607900, 451430, 465348, 165000),
  ('FORD RANGER DC 4X4', 2025, 'infinia-diesel', 66636600, 451430, 465348, 165000),
  ('FORD RANGER DC 4X4', 2024, 'infinia-diesel', 63045400, 451430, 465348, 165000),
  ('FORD RANGER DC 4X4', 2023, 'infinia-diesel', 59893100, 451430, 465348, 165000),
  ('FORD RANGER DC 4X4', 2022, 'infinia-diesel', 36016600, 451430, 465348, 165000),
  ('FORD RANGER DC 4X4', 2021, 'infinia-diesel', 34848700, 451430, 465348, 165000)
) as v(modelo, anio, combustible, precio_vehiculo, precio_service, precio_cubierta, precio_vtv)
where not exists (select 1 from public.simkm_modelos);
