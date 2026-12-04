# Panel General — Gestión de flota

Un solo sitio con la portada del panel y las siete aplicaciones de flota, cada una en su carpeta:

| Aplicación | Dirección | Carpeta |
|---|---|---|
| Auditoría de km | `/auditoria-km/` | `apps/auditoria-km` |
| Pólizas de flota | `/polizas/` | `apps/polizas` |
| Viajes y paradas | `/viajes-paradas/` | `apps/viajes-paradas` |
| GPS y litros YPF | `/gps-consumos/` | `apps/gps-consumos` |
| Neumáticos | `/neumaticos/` | `apps/neumaticos` |
| Indicadores GV | `/indicadores-gv/` | `apps/indicadores-gv` |
| Simulador de costo por km | `/simulador-costo-km/` | `apps/simulador-costo-km` |

No hay login en ninguna app (Pólizas entra con un usuario fijo; ver `apps/polizas/README.md`, sección **Ingreso**). Todas las apps siguen usando el mismo proyecto de Supabase que ya tenían.

## Estructura

```
index.html                    Portada: emblema al centro y las apps en arco
manifest.webmanifest          Instalación del panel como app (ícono = emblema)
sw.js                         Service worker de la portada
icons/emblema.svg             Emblema central en vector
icons/icon-*.png …            Íconos de instalación (PC, Android, iPhone) y favicon
icons/apps/*.png              Ícono de cada aplicación, tal como lo tiene definido
apps/<carpeta>/               Código de cada aplicación
scripts/build.mjs             Arma dist/ para publicar
scripts/volver-al-panel.html  Botón para volver a la portada (se agrega al publicar)
vercel.json                   Configuración de Vercel
```

## Publicar en Vercel

1. Subí esta carpeta a un repositorio nuevo de GitHub.
2. En Vercel: **Add New → Project** e importá el repositorio. `vercel.json` ya indica el
   comando (`npm run build`) y la carpeta de salida (`dist`).
3. En **Environment Variables** cargá las de Pólizas, igual que en su proyecto anterior:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY`
4. **Deploy**. Cada `git push` a `main` vuelve a publicar todo.

En **Settings → Build and Deployment** del proyecto de Vercel tiene que quedar:

- **Root Directory**: vacío (la raíz del repositorio). Si apunta a `apps/polizas`, Vercel ignora
  `vercel.json` y publica Pólizas sola en `/`, en lugar de la portada.
- **Framework Preset**: Other. Los campos Build Command y Output Directory pueden quedar sin tocar,
  porque `vercel.json` los fija.

Si el panel se publica en el mismo proyecto o dominio que antes usaba Pólizas, el dominio pasa a
mostrar la portada; Pólizas queda en `/polizas/`.

## Si en la portada aparece Pólizas

1. Abrí `https://<dominio>/polizas/`.
   - **Da 404**: lo publicado es solo Pólizas. Revisá el **Root Directory** (arriba) y que el
     proyecto de Vercel esté conectado a este repositorio (Settings → Git). Después, **Redeploy**.
   - **Abre Pólizas**: el sitio está bien y lo que muestra Pólizas es el navegador o el acceso instalado.
2. Si usás un acceso instalado o un favorito de la Pólizas anterior, desinstalalo y entrá a la
   dirección del panel. En el celular: borrá el ícono viejo y volvé a **Agregar a inicio** desde la portada.
3. Si sigue igual en una computadora: en el navegador, F12 → Application → Storage →
   **Clear site data**, y recargá.

El panel se instala con un `id` propio (`/?app=panel-general`), así el navegador no lo confunde con
otra app instalada antes en la raíz del mismo dominio.

Requiere Node 22.12 o superior (lo pide Vite para compilar Pólizas; Vercel lo toma de `package.json`).

El build se corta con un mensaje claro si en Vercel faltan esas variables, o si en `dist/index.html`
no queda la portada. Conviene subir `apps/polizas/package-lock.json` (se crea con `npm install` dentro
de esa carpeta): con él, cada publicación instala exactamente las mismas versiones (`npm ci`).

## Probar en la computadora

```bash
npm run build                 # o: SIN_POLIZAS=1 npm run build  (saltea Pólizas)
cd dist && python3 -m http.server 8080
```

Abrí `http://localhost:8080`. Pólizas necesita `apps/polizas/.env.local` con las dos variables de arriba.

## Instalar el panel

En la portada, el botón **Instalar en este dispositivo** aparece en Chrome y Edge (PC y Android).
En iPhone o iPad: Compartir → **Agregar a inicio**. El ícono instalado es el emblema central.

Cada aplicación muestra arriba a la izquierda un botón redondo flotante con el emblema para volver
a la portada, en el navegador y en la app instalada. Lo agrega `scripts/volver-al-panel.html` al publicar.

## Agregar una aplicación

1. Copiá la app en `apps/<carpeta>`. Tiene que usar rutas relativas (`./archivo`, no `/archivo`).
2. Copiá su ícono a `icons/apps/<carpeta>.png` (cuadrado, 256 px alcanza).
3. Sumá una línea en la lista `APPS` de `index.html`. El arco se reparte solo.
4. Sumá la carpeta en `ESTATICAS` de `scripts/build.mjs` (o en `CON_BUILD` si usa Vite)
   y en la lista `APPS` de `sw.js`.
5. Si tiene service worker, el nombre de su caché tiene que empezar con un prefijo propio,
   y al limpiar cachés viejas tiene que borrar solo las de ese prefijo.

## Cambios hechos a las apps para que convivan en el mismo sitio

- **Neumáticos**: rutas absolutas (`/icons/…`, `/sw.js`, `/manifest.webmanifest`) pasadas a
  relativas; `id`, `start_url` y `scope` del manifest pasados a `./`.
- **Pólizas**: se compila con base `/polizas/`; el manifest usa rutas relativas y la imagen
  `factura-pdf.png` toma la base de Vite.
- **Todas las que tienen service worker**: al actualizarse borran solo sus propias cachés.
  Antes borraban todas las del dominio, lo que en un sitio compartido vaciaba las de las otras apps.

Desde ahora, los cambios a cualquier aplicación se hacen en este repositorio. Los repositorios y
deploys anteriores pueden quedar como respaldo o darse de baja.
