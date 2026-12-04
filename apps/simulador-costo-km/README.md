# Simulador de costo por km

Calcula el costo mensual y por km de cada modelo de la flota, con la misma lógica que la planilla
`Simulador_de_Costo_x_km_2026.xlsx`. Es HTML y JavaScript puro, sin build, como las demás apps estáticas del panel.

## Qué hace

- **Simulación**: tabla agrupada por modelo con el costo por km de cada año, la composición
  (vehículo, combustible, mantenimiento, seguro/patente/VTV), el costo por mes y el precio ACARA.
  "Detalle por concepto" muestra las mismas columnas que la planilla. Tocando una fila se abre
  el cálculo de cada concepto con los números usados.
- **Variables del simulador** y **precios de referencia** (precio del litro de cada combustible)
  se cambian a la izquierda y el resultado se recalcula al instante.
- **Modelos y precios**: alta, baja y edición de modelos y años (precio ACARA, service, cubierta
  por unidad, VTV anual, combustible y, si hace falta, km por litro propio). El nombre del modelo
  se edita una vez y se aplica a todos sus años. "+ Año" agrega el año siguiente copiando
  service, cubiertas, VTV y combustible; "⧉" duplica una fila.
- Un año igual o mayor al actual se marca como **0 km**.
- **Guardar** reemplaza los datos en Supabase (no se guarda historial). Hasta entonces los cambios
  quedan solo en pantalla, resaltados; **Descartar** vuelve a lo guardado. También Ctrl+S.
- **Exportar CSV** (separador `;`, coma decimal) con los resultados y las variables usadas.
- Instalable como app, con copia local para abrir sin conexión (sin conexión se puede simular pero no guardar).

## Cálculo (igual que la planilla)

| Concepto | Por mes |
|---|---|
| Valor residual | precio ÷ (1 + valor residual %) |
| Amortización | (precio − valor residual) ÷ años ÷ 12 |
| Service | precio service ÷ (service cada km ÷ recorrido mensual) |
| Seguro | precio × seguro % ÷ 6 |
| Cubiertas | precio cubierta × cubiertas por cambio ÷ (cambio cada km ÷ recorrido) |
| Patente | precio × patente % |
| Reparaciones menores | precio × % ÷ años ÷ 12 |
| Otras reparaciones | precio × % ÷ años ÷ 12 |
| Combustible | recorrido ÷ km por litro × precio del litro |
| VTV | VTV anual ÷ 12 |

**Costo por km** = suma de lo mensual ÷ recorrido mensual. La planilla usaba siempre 4 cubiertas por
cambio; ahora es una variable (4 por defecto). El km por litro general se puede reemplazar por modelo.

## Puesta en marcha

1. Supabase → **SQL Editor** → pegar `supabase/simulador_costo_km.sql` y ejecutar. Crea
   `simkm_parametros` (una fila), `simkm_combustibles`, `simkm_modelos` y la función
   `simkm_guardar`, y carga los datos de la planilla. Se puede volver a correr: no pisa datos.
2. La conexión (URL y anon key) está al comienzo del script de `index.html`, la misma de las demás apps.
3. Al publicar cambios grandes, subir `VERSION` en `sw.js`.

## Seguridad

Como las apps del panel no tienen login, las tablas `simkm_*` permiten leer y escribir con la anon key.
Son datos de precios sin información personal, pero cualquiera con la key podría modificarlos.
Si se agrega login, cambiar `anon, authenticated` por `authenticated` en las políticas del SQL.
