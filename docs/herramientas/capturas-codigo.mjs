// Genera imágenes PNG de fragmentos reales del código (estilo ventana de editor) para la presentación.
// Uso (desde la raíz del proyecto):  node docs/herramientas/capturas-codigo.mjs
// El texto se lee de los archivos del proyecto con los números de línea reales.
import { spawn } from "node:child_process";
import { readFileSync, writeFileSync, mkdirSync, mkdtempSync, existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname, resolve, extname, basename } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const RAIZ = resolve(dirname(fileURLToPath(import.meta.url)), "../..");
const SALIDA = join(RAIZ, "docs/presentacion/img");
const J = "src/main/java/com/marcos/sistemaestudiantes/";
const T = "src/main/resources/templates/";

// nombre de la imagen, archivo, rangos de líneas [desde, hasta]
const FRAGMENTOS = [
    ["codigo-controller", J + "controller/CursoController.java", [[15, 23], [35, 36], [40, 43], [45, 58]]],
    ["codigo-service", J + "service/CursoService.java", [[17, 25], [52, 68]]],
    ["codigo-repository", J + "repository/CursoRepository.java", [[12, 24]]],
    ["codigo-repository-funcion", J + "repository/SesionClaseRepository.java", [[18, 25]]],
    ["codigo-entidad", J + "model/Seccion.java", [[7, 34]]],
    ["codigo-trigger", "base de datos/basededatosuniversidad.sql", [[859, 863]]],
    ["codigo-error-bd", J + "service/MatriculaService.java", [[384, 390]]],
    ["codigo-seguridad-api", J + "config/SecurityConfig.java", [[30, 33], [43, 67]]],
    ["codigo-seguridad-web", J + "config/SecurityConfig.java", [[70, 79], [85, 85], [88, 106]]],
    ["codigo-userdetails", J + "service/UsuarioSecurityService.java", [[17, 43]]],
    ["codigo-propiedad-seccion", J + "controller/SeccionDocenteController.java", [[294, 302]]],
    ["codigo-bcrypt-uso", J + "service/UsuarioService.java", [[198, 208]]],
    ["codigo-dto", J + "dto/CursoRequestDto.java", [[8, 23]]],
    ["codigo-advice", J + "controller/api/ApiExceptionHandler.java", [[26, 53]]],
    ["codigo-thymeleaf", T + "cursos/cursos.html", [[11, 12], [163, 171]]],
    ["codigo-fragmento", T + "fragments/sidebar.html", [[10, 10], [28, 36]]]
];

const LENGUAJE = { ".java": "java", ".sql": "sql", ".html": "xml" };

const CHROME = ["C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe",
    "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe"].find(existsSync);
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
const puerto = 9400 + Math.floor(Math.random() * 400);
const perfil = mkdtempSync(join(tmpdir(), "khipu-codigo-"));
const chrome = spawn(CHROME, ["--headless=new", `--remote-debugging-port=${puerto}`, `--user-data-dir=${perfil}`,
    "--no-first-run", "--allow-file-access-from-files", "about:blank"], { stdio: "ignore" });

let ws;
for (let i = 0; i < 60 && !ws; i++) {
    try {
        const p = (await (await fetch(`http://127.0.0.1:${puerto}/json`)).json()).find((t) => t.type === "page");
        if (p) ws = new WebSocket(p.webSocketDebuggerUrl);
    } catch { }
    if (!ws) await esperar(250);
}
if (ws.readyState !== WebSocket.OPEN) await new Promise((r) => ws.addEventListener("open", r));
let idMsg = 0;
const pendientes = new Map();
ws.addEventListener("message", (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pendientes.has(m.id)) { pendientes.get(m.id)(m); pendientes.delete(m.id); }
});
const cdp = (method, params = {}) => new Promise((r, rechazar) => {
    const id = ++idMsg; pendientes.set(id, r); ws.send(JSON.stringify({ id, method, params }));
    setTimeout(() => { if (pendientes.delete(id)) rechazar(new Error("Sin respuesta: " + method)); }, 60000);
});
const evaluar = async (expr) => (await cdp("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true })).result?.result?.value;
await cdp("Page.enable");
await cdp("Emulation.setDeviceMetricsOverride", { width: 1980, height: 1400, deviceScaleFactor: 2, mobile: false });

const escapar = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
mkdirSync(SALIDA, { recursive: true });
const tmp = mkdtempSync(join(tmpdir(), "khipu-codigo-html-"));

for (const [nombre, archivo, rangos] of FRAGMENTOS) {
    const lineas = readFileSync(join(RAIZ, archivo), "utf8").replace(/\r\n/g, "\n").split("\n");
    // Quitar la sangría común para aprovechar el ancho
    const usadas = rangos.flatMap(([a, b]) => lineas.slice(a - 1, b)).filter((l) => l.trim());
    const sangria = Math.min(...usadas.map((l) => l.match(/^ */)[0].length));
    let numeros = "";
    let codigo = "";
    rangos.forEach(([a, b], i) => {
        if (i > 0) { numeros += "⋮\n"; codigo += "\n"; }
        for (let n = a; n <= b; n++) {
            numeros += n + "\n";
            codigo += lineas[n - 1].slice(sangria) + "\n";
        }
    });
    const html = `<!DOCTYPE html><html><head><meta charset="utf-8">
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets@11.9.0/styles/github-dark.min.css">
<script src="https://cdn.jsdelivr.net/npm/@highlightjs/cdn-assets@11.9.0/highlight.min.js"></script>
<style>
body { margin: 0; padding: 24px; background: transparent; font-family: "Segoe UI", Arial, sans-serif; }
.ventana { display: inline-block; min-width: 760px; max-width: 1900px; border-radius: 12px; overflow: hidden;
    background: #0D1117; box-shadow: 0 10px 28px rgba(15,23,42,.35); }
.barra { display: flex; align-items: center; gap: 8px; padding: 10px 14px; background: #161B22; border-bottom: 1px solid #30363D; }
.punto { width: 12px; height: 12px; border-radius: 50%; }
.archivo { margin-left: 10px; color: #C9D1D9; font-size: 14px; }
.ruta { color: #8B949E; }
.cuerpo { display: flex; padding: 14px 18px 16px 0; font-family: Consolas, "Cascadia Mono", monospace; font-size: 15.5px; line-height: 1.5; }
.numeros { color: #6E7681; text-align: right; padding: 0 14px 0 16px; user-select: none; white-space: pre; }
pre { margin: 0; } pre code.hljs { padding: 0 !important; display: block; background: transparent; white-space: pre; line-height: 1.5; }
</style></head><body>
<div class="ventana" id="ventana">
  <div class="barra"><span class="punto" style="background:#FF5F57"></span><span class="punto" style="background:#FEBC2E"></span>
  <span class="punto" style="background:#28C840"></span>
  <span class="archivo"><span class="ruta">${escapar(dirname(archivo).replace(/^src\/main\/(java\/com\/marcos\/sistemaestudiantes|resources)\//, ""))}/</span>${escapar(basename(archivo))}</span></div>
  <div class="cuerpo"><div class="numeros">${numeros.trimEnd()}</div>
  <pre><code class="language-${LENGUAJE[extname(archivo)]}">${escapar(codigo.trimEnd())}</code></pre></div>
</div>
<script>document.querySelectorAll("pre code").forEach((b) => hljs.highlightElement(b)); window.listo = true;</script>
</body></html>`;
    const ruta = join(tmp, nombre + ".html");
    writeFileSync(ruta, html);
    await cdp("Page.navigate", { url: pathToFileURL(ruta).href });
    for (let i = 0; i < 80 && !(await evaluar("window.listo === true").catch(() => false)); i++) await esperar(150);
    await evaluar("document.fonts.ready.then(() => true)");
    const caja = await evaluar(`(() => { const r = document.getElementById("ventana").getBoundingClientRect(); return { x: r.x - 16, y: r.y - 8, width: r.width + 32, height: r.height + 30 }; })()`);
    const r = await cdp("Page.captureScreenshot", { format: "png", captureBeyondViewport: true, clip: { ...caja, scale: 1 } });
    writeFileSync(join(SALIDA, nombre + ".png"), Buffer.from(r.result.data, "base64"));
    console.log(nombre, Math.round(caja.width) + "x" + Math.round(caja.height));
}
ws.close();
chrome.kill();
