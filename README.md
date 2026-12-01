# Panel General — Gestión de flota

Un solo sitio con la portada del panel y las seis aplicaciones de flota, cada una en su carpeta:

| Aplicación | Dirección | Carpeta |
|---|---|---|
| Auditoría de km | `/auditoria-km/` | `apps/auditoria-km` |
| Pólizas de flota | `/polizas/` | `apps/polizas` |
| Viajes y paradas | `/viajes-paradas/` | `apps/viajes-paradas` |
| GPS y litros YPF | `/gps-consumos/` | `apps/gps-consumos` |
| Neumáticos | `/neumaticos/` | `apps/neumaticos` |
| Indicadores GV | `/indicadores-gv/` | `apps/indicadores-gv` |

No hay login. Todas las apps siguen usando el mismo proyecto de Supabase que ya tenían.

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

Requiere Node 22.12 o superior (lo pide Vite para compilar Pólizas; Vercel lo toma de `package.json`).

## Probar en la computadora

```bash
npm run build                 # o: SIN_POLIZAS=1 npm run build  (saltea Pólizas)
cd dist && python3 -m http.server 8080
```

Abrí `http://localhost:8080`. Pólizas necesita `apps/polizas/.env.local` con las dos variables de arriba.

## Instalar el panel

En la portada, el botón **Instalar en este dispositivo** aparece en Chrome y Edge (PC y Android).
En iPhone o iPad: Compartir → **Agregar a inicio**. El ícono instalado es el emblema central.

Con el panel instalado, cada aplicación muestra abajo a la izquierda un botón redondo con el emblema
para volver a la portada. En el navegador común no aparece, porque ahí ya está el botón "atrás".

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
