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
const ESTATICAS = ["gps-consumos", "viajes-paradas", "neumaticos", "auditoria-km", "indicadores-gv"];
const CON_BUILD = ["polizas"];
const NO_PUBLICAR = new Set(["README.md", "supabase", ".gitignore", ".env.example", ".env.local", "node_modules", "vercel.json"]);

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
    execSync("npm install --no-audit --no-fund", { cwd, stdio: "inherit" });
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

console.log(`\nListo: ${publicadas.length} apps en ${DIST}/`);
