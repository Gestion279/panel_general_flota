// Arma la carpeta dist/ que publica Vercel:
//   /                 → portada del Panel General
//   /<carpeta>/       → cada aplicación de apps/<carpeta>
// Las apps estáticas se copian tal cual; Pólizas se compila con Vite.
// A cada app se le agrega el botón para volver al panel.
//
// Uso: npm run build
// Para probar sin compilar Pólizas (por ejemplo sin internet): SIN_POLIZAS=1 npm run build
import { cpSync, rmSync, mkdirSync, readFileSync, writeFileSync, existsSync } from "node:fs";
import { basename, join } from "node:path";
import { execSync } from "node:child_process";

const DIST = "dist";
const ESTATICAS = ["gps-consumos", "viajes-paradas", "neumaticos", "auditoria-km", "indicadores-gv", "simulador-costo-km"];
const CON_BUILD = ["polizas"];
const NO_PUBLICAR = new Set(["README.md", "supabase", ".gitignore", ".env.example", ".env.local", "node_modules", "vercel.json"]);

// Tiene que correr desde la raíz del repositorio. Si en Vercel el "Root Directory"
// apunta a una subcarpeta (por ejemplo apps/polizas), este script ni siquiera se
// ejecuta y Vercel publica esa app sola en "/": revisar Settings → Build and Deployment.
if (!existsSync("apps") || !readFileSync("index.html", "utf8").includes("<h1>Panel General</h1>")) {
  throw new Error("build.mjs se tiene que ejecutar desde la raíz del Panel General.");
}

// En Vercel, sin estas variables Pólizas se publica pero no conecta con la base.
if (process.env.VERCEL && !process.env.SIN_POLIZAS) {
  const faltan = ["VITE_SUPABASE_URL", "VITE_SUPABASE_PUBLISHABLE_KEY"].filter(
    (v) => !process.env[v] && !(v === "VITE_SUPABASE_PUBLISHABLE_KEY" && process.env.VITE_SUPABASE_ANON_KEY)
  );
  if (faltan.length) throw new Error(`Faltan variables de entorno en Vercel para Pólizas: ${faltan.join(", ")}`);
}

rmSync(DIST, { recursive: true, force: true });
mkdirSync(DIST);

// Portada
for (const f of ["index.html", "manifest.webmanifest", "sw.js", "icons"]) {
  cpSync(f, join(DIST, f), { recursive: true });
}

// Apps sin build
for (const app of ESTATICAS) {
  cpSync(join("apps", app), join(DIST, app), {
    recursive: true,
    filter: (src) => !NO_PUBLICAR.has(basename(src)),
  });
  console.log(`✓ ${app}`);
}

// Pólizas (Vite)
const publicadas = [...ESTATICAS];
if (process.env.SIN_POLIZAS) {
  console.log("– polizas: omitida (SIN_POLIZAS)");
} else {
  for (const app of CON_BUILD) {
    const cwd = join("apps", app);
    // Con package-lock.json se instala exactamente lo mismo en cada publicación.
    const instalar = existsSync(join(cwd, "package-lock.json")) ? "npm ci" : "npm install";
    execSync(`${instalar} --no-audit --no-fund`, { cwd, stdio: "inherit" });
    execSync(`npx vite build --base=/${app}/ --outDir ../../${DIST}/${app} --emptyOutDir`, { cwd, stdio: "inherit" });
    publicadas.push(app);
    console.log(`✓ ${app}`);
  }
}

// Botón "volver al panel"
const boton = readFileSync("scripts/volver-al-panel.html", "utf8");
for (const app of publicadas) {
  const archivo = join(DIST, app, "index.html");
  if (!existsSync(archivo)) throw new Error(`No se encontró ${archivo}`);
  const html = readFileSync(archivo, "utf8");
  const i = html.lastIndexOf("</body>");
  if (i === -1) throw new Error(`${archivo} no tiene </body>`);
  writeFileSync(archivo, html.slice(0, i) + boton + html.slice(i));
}

// Control final: en "/" tiene que quedar la portada, no una de las apps.
const portada = readFileSync(join(DIST, "index.html"), "utf8");
if (!portada.includes("<title>Panel General")) throw new Error(`${DIST}/index.html no es la portada del Panel General`);

console.log(`\nListo: ${publicadas.length} apps en ${DIST}/`);
