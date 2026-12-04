# Auditoría de km

Aplicación web para auditar los kilómetros de la flota comparando, por vehículo y mes, las tres fuentes que ya están en Supabase:

| Fuente | Tabla | Qué aporta |
|---|---|---|
| Informe GV | `gv_indicadores_mensuales` | Km recorridos cargados en la planilla mensual |
| GPS | `gps_reportes` | Distancia informada por el equipo GPS |
| Odómetro YPF | `ypf_consumos` | Diferencia de odómetro entre cargas de combustible |

Es HTML y JavaScript puro, sin build, igual que `indicadores_gv` y `gps_resumen_litrosypf`. Solo **lee** datos: no modifica ninguna tabla.

## Qué hace

- **¿Qué fuente falla?**: arriba de todo, una tarjeta por fuente (Informe GV, GPS, odómetro YPF) y otra para los registros sin consenso, con los registros con error (un registro es un vehículo en un mes) y en cuántos vehículos están, el desglose por tipo y la evolución mes a mes. "Ver estos registros" filtra la tabla por esa fuente. Debajo, los totales del período contra la referencia por consenso.
- **Vehículo y mes**: tabla con los km de las tres fuentes, el km de referencia (y qué fuentes la respaldan), la diferencia de cada fuente contra la referencia y el diagnóstico. La diferencia de la fuente con error se resalta. Por defecto se ordena por km de referencia, de mayor a menor; cualquier columna se ordena con un clic.
- **Matriz**: patentes × meses; cada celda dice qué fuente falla (GV, GPS, YPF, 15k+, ? sin consenso, 0h sin encendido) y las celdas que coinciden quedan casi en blanco. Columna con la fuente que más falla por vehículo y totales por mes.
- **Por tipo de error**: los casos agrupados por tipo, ordenados por magnitud, incluidos los registros con salto de odómetro de YPF de más de 15.000 km entre la primera y la última carga del mes.
- **Fuentes por vehículo**: para cada patente, porcentaje de sus meses evaluados en que cada fuente tuvo un error, con una acción sugerida (revisar equipo GPS, controlar carga del Informe GV, revisar cargas en YPF), errores del Informe GV por zona y equipos GPS a revisar.
- **Detalle de vehículo** (clic en cualquier fila o celda): el mes elegido con cada fuente contra la referencia y la franja de tolerancia, la confiabilidad de cada fuente, el gráfico mes a mes con la referencia (los valores fuera de escala se marcan aparte) y todas las cargas de YPF con su odómetro.
- **Más de 15.000 km**: el Informe GV o el GPS con más de 15.000 km en un mes, y el odómetro de YPF cuando la diferencia entre la primera y la última carga del mes supera ese valor, se cuentan como error de esa fuente. No se modifican en Supabase ni se usan en los totales; la referencia de ese mes sale de las otras fuentes. El máximo se cambia en la constante `MAX_KM_REGISTRO` de `index.html`.
- **Exportar CSV** con lo filtrado, listo para abrir en Excel (separador `;` y coma decimal).
- **Uso en celular**: en pantallas chicas la tabla se convierte en tarjetas, los filtros se pliegan detrás del botón "Filtros" y el detalle de vehículo ocupa toda la pantalla.
- **Instalable como app** en Android, iPhone y computadora, con ícono propio y ventana sin barra del navegador.
- **Sin conexión**: si no hay internet, muestra los últimos datos descargados en ese dispositivo y avisa la fecha.

## Instalar en el celular

La app tiene que estar publicada en una dirección `https` (Vercel o GitHub Pages lo hacen solos).

- **Android (Chrome)**: abrí el link y tocá **Instalar app** en el encabezado, o el menú ⋮ → *Instalar aplicación*.
- **iPhone o iPad (Safari)**: tocá **Instalar app** para ver los pasos, o directamente Compartir → *Agregar a inicio*.
- **Computadora (Chrome o Edge)**: botón **Instalar app** o el ícono de instalar en la barra de direcciones.

Cuando publiques cambios importantes, subí el número de `VERSION` en `sw.js` para que los dispositivos que ya la instalaron descarguen la versión nueva.

### Referencia por consenso y estados

Ninguna fuente se toma como verdad absoluta: el **km de referencia** de cada registro (vehículo y mes) sale del acuerdo entre las fuentes. Se calcula en la app, así que no hace falta cambiar nada en Supabase (la columna `km_referencia` de la vista ya no se usa).

1. **Fuentes válidas.** Se descartan los registros de más de 15.000 km, el Informe GV con más de 30 km/L, el GPS sin horas de motor o marcado atípico y el odómetro de YPF que cubre menos del 90 % del mes.
2. **Comparación de a pares.** Dos fuentes coinciden si difieren menos que la tolerancia o menos de 300 km (así los vehículos con poco recorrido no saltan por diferencias chicas); si una de las dos es el odómetro de YPF se suma su margen de ±10 %. Si las tres coinciden, la referencia es la mediana. Si dos coinciden y la tercera no, el error es de la tercera, sea cual sea, y la referencia es el promedio de las dos.
3. **Desempate por combustible.** Si no hay acuerdo, se estima el km del mes con los litros cargados (YPF, o los del Informe GV si no hay) por el km/L habitual del vehículo: la mediana de los meses en que las fuentes coincidieron (por vehículo con 3 meses o más; si no, por modelo o de toda la flota). La fuente que cae dentro del ±20 % de esa estimación es la correcta y las que quedan afuera tienen error.
4. **Fuente más confiable.** Si tampoco alcanza, se toma como referencia la fuente que menos falla en ese vehículo, sin marcar error a las demás, y el registro queda "Sin consenso" para revisar a mano.

Las tarjetas de arriba cuentan solo los **errores**; los desvíos menores se muestran aparte como "a revisar". Los umbrales están en las constantes `MIN_DIF_KM`, `ERROR_MIN_KM` y `ERROR_FACTOR` de `index.html`.

En el detalle de cada vehículo se ve la **confiabilidad de cada fuente**: en cuántos de los meses comparados no coincidió con las demás.

| Estado | Significado |
|---|---|
| Más de 15.000 km | Informe GV o GPS informan más de 15.000 km en el mes. Error de carga; no se usa en totales. |
| Imposible | Los km del Informe GV darían más de 30 km por litro. Suele ser el odómetro cargado como km. |
| Litros sin km | El Informe GV tiene litros pero menos de 50 km, y la referencia indica 500 km o más. |
| Litros sin recorrido | El Informe GV tiene litros y 0 km, pero el vehículo casi no se movió: los km están bien; revisar los litros. A revisar. |
| Falta en Informe GV | La referencia registra recorrido y el Informe GV tiene 0 km o no tiene fila para ese vehículo y mes. Es error desde 500 km; por debajo, a revisar. |
| Fuera del Informe GV | Mes anterior a que el vehículo aparezca en el Informe GV o posterior a que deje de aparecer: no se cuenta como faltante. |
| No está en el Informe GV | El vehículo no figura en el Informe GV en ningún mes: no se cuenta como faltante. |
| Error Informe GV | GPS y odómetro coinciden (o el combustible lo confirma) y el Informe GV se aparta más del doble de la tolerancia y más de 500 km. |
| Desvío Informe GV | El Informe GV se aparta más que la tolerancia, pero menos del doble o de 500 km. A revisar; no cuenta como error. |
| Error GPS | Informe GV y odómetro coinciden (o el combustible lo confirma) y el GPS se aparta más del doble de la tolerancia y más de 500 km: revisar el equipo. |
| Desvío GPS | Igual, con una diferencia menor. A revisar. |
| Error odómetro YPF | Informe GV y GPS coinciden y el odómetro de YPF se aparta más del doble de (tolerancia + 10 %) y más de 500 km. |
| Desvío odómetro YPF | Igual, con una diferencia menor. A revisar. |
| Sin consenso | Las fuentes no coinciden y no se puede decidir cuál falla, o fallan dos a la vez. |
| GPS sin encendido | El GPS informa 0 horas de motor; no se usa en el consenso. Cuenta para el GPS solo si además se aparta de la referencia (a revisar). |
| GPS atípico | El reporte GPS fue marcado atípico al importarlo; no se usa en el consenso. |
| Sin referencia | Hay km en el Informe GV pero ninguna otra fuente; solo se compara con el combustible. |
| Coincide | Las fuentes válidas coinciden dentro de la tolerancia. |

La tolerancia (15 % por defecto) se elige en pantalla entre 10, 15, 20 y 25 %.

Al abrir, el período queda seleccionado en los meses en que están disponibles las tres fuentes. Un mes cuenta para una fuente si tiene datos de al menos la mitad de los vehículos que esa fuente informa en un mes típico, así no se toman meses con datos sueltos ni el mes en curso todavía incompleto. El rango se puede cambiar desde los filtros.

### Limpieza del odómetro de YPF

Las vistas descartan lecturas de relleno (1234, 12345, 123123…), odómetros congelados que se repiten durante semanas, retrocesos y saltos de más de 1.500 km por día. Cada tramo entre dos cargas válidas se reparte entre los meses según los días. Los tramos de más de 62 días no se usan. Por cómo caen las cargas, el km mensual del odómetro tiene un margen de ±10 %.

## Puesta en marcha

### 1. Crear las vistas en Supabase

1. Entrá al proyecto (`https://oixzkvkybqexvrzwzwis.supabase.co`) → **SQL Editor** → *New query*.
2. Pegá el contenido de `supabase/conciliacion_km.sql` y ejecutalo.
3. Se crean tres vistas: `v_ypf_odometro_limpio`, `v_km_ypf_mensual` y `v_km_conciliacion`. Las tablas no se tocan. El script se puede volver a correr.

Las vistas usan `security_invoker`, así que respetan las políticas RLS de las tablas de origen: la app ve exactamente lo que la anon key ya puede leer en esas tablas.

### 2. Conexión

La URL del proyecto y la anon public key están fijas al comienzo del script de `index.html` (`SUPABASE_URL` y `SUPABASE_ANON_KEY`). Todos los usuarios entran directo, sin configurar nada. Si algún día cambia la key, se edita ahí. Nunca uses la `service_role`.

### 3. Publicar

```bash
git init
git add .
git commit -m "Auditoría de km"
git branch -M main
git remote add origin https://github.com/Gestion279/auditoria_km.git
git push -u origin main
```

Después importá el repositorio en Vercel (o activá GitHub Pages). No requiere build: el directorio raíz es el sitio.

## Archivos

| Archivo | Qué es |
|---|---|
| `index.html` | La aplicación completa, con la conexión al proyecto |
| `manifest.webmanifest` | Nombre, colores e íconos para instalarla como app |
| `sw.js` | Service worker: permite instalarla y abrirla sin conexión |
| `icons/` | Íconos de la app |
| `supabase/conciliacion_km.sql` | Vistas de conciliación |

## Seguridad

Los otros dos repositorios dejan las tablas con políticas que permiten insertar y actualizar con la anon key, y esa key está publicada en el repositorio. Esta app no escribe nada, pero conviene restringir la escritura de `gv_indicadores_mensuales`, `gps_reportes` e `ypf_consumos` a usuarios autenticados.
