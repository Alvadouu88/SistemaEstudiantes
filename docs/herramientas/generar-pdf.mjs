// Genera los PDF del manual de usuario y de la documentación técnica a partir de los .md.
// Uso (desde la raíz del proyecto):  node docs/herramientas/generar-pdf.mjs
// Requiere Google Chrome (o Edge) instalado, Python con pypdf y conexión a internet
// (marked y mermaid se cargan desde jsdelivr al renderizar).
import { spawn, execFileSync } from "node:child_process";
import { readFileSync, writeFileSync, mkdtempSync, existsSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const AQUI = dirname(fileURLToPath(import.meta.url));
const DOCS = resolve(AQUI, "..");
const LOGO = resolve(DOCS, "../src/main/resources/static/images/logo2.png");

const DOCUMENTOS = [
    {
        md: join(DOCS, "manual/manual-usuario.md"),
        pdf: join(DOCS, "manual/Manual-de-usuario-Khipu.pdf"),
        tipo: "Manual de usuario",
        niveles: [1, 2]          // niveles de título que van al índice
    },
    {
        md: join(DOCS, "documentacion-tecnica.md"),
        pdf: join(DOCS, "Documentacion-tecnica-Khipu.pdf"),
        tipo: "Documentación técnica",
        niveles: [2, 3]
    }
];

const CHROME = [
    "C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe",
    "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe"
].find(existsSync);

// ==================== 1. Conexión con Chrome (CDP) ====================
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));
const perfil = mkdtempSync(join(tmpdir(), "khipu-pdf-"));
const puerto = 9400 + Math.floor(Math.random() * 400);
const chrome = spawn(CHROME, ["--headless=new", `--remote-debugging-port=${puerto}`, `--user-data-dir=${perfil}`,
    "--no-first-run", "--allow-file-access-from-files", "about:blank"], { stdio: "ignore" });

let ws;
for (let i = 0; i < 60 && !ws; i++) {
    try {
        const pagina = (await (await fetch(`http://127.0.0.1:${puerto}/json`)).json()).find((t) => t.type === "page");
        if (pagina) ws = new WebSocket(pagina.webSocketDebuggerUrl);
    } catch { }
    await esperar(250);
}
if (ws.readyState !== WebSocket.OPEN) await new Promise((r) => ws.addEventListener("open", r));
let idMsg = 0;
const pendientes = new Map();
ws.addEventListener("message", (ev) => {
    const m = JSON.parse(ev.data);
    if (m.id && pendientes.has(m.id)) { pendientes.get(m.id)(m); pendientes.delete(m.id); }
    else if (m.method === "Runtime.exceptionThrown") console.error("Error en la página:", m.params.exceptionDetails?.exception?.description || m.params.exceptionDetails?.text);
    else if (m.method === "Runtime.consoleAPICalled" && m.params.type === "error") console.error("Consola:", m.params.args.map((x) => x.value ?? x.description).join(" "));
});
const cdp = (method, params = {}, ms = 120000) => new Promise((r, rechazar) => {
    const id = ++idMsg; pendientes.set(id, r); ws.send(JSON.stringify({ id, method, params }));
    setTimeout(() => { if (pendientes.delete(id)) rechazar(new Error("Sin respuesta de Chrome: " + method)); }, ms);
});
const log = (...a) => { if (process.env.DEPURAR) console.error(new Date().toISOString().slice(11, 19), ...a); };
const evaluar = async (expr) => {
    const r = (await cdp("Runtime.evaluate", { expression: expr, awaitPromise: true, returnByValue: true }, 15000)).result;
    if (r?.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || "error JS");
    return r?.result?.value;
};
const abrir = async (archivo) => {
    log("abriendo", archivo);
    await cdp("Page.navigate", { url: pathToFileURL(archivo).href });
    for (let i = 0; i < 240; i++) {
        await esperar(250);
        try { if (await evaluar("window.listo === true")) return; } catch { }
    }
    throw new Error("La página no terminó de renderizar: " + archivo);
};
const imprimir = async (destino, piePagina) => {
    log("imprimiendo", destino);
    const r = await cdp("Page.printToPDF", {
        printBackground: true, preferCSSPageSize: true,
        displayHeaderFooter: Boolean(piePagina),
        headerTemplate: "<span></span>",
        footerTemplate: piePagina || "<span></span>",
        ...(piePagina ? { marginTop: 0.7, marginBottom: 0.75, marginLeft: 0.7, marginRight: 0.7 } : { marginTop: 0, marginBottom: 0, marginLeft: 0, marginRight: 0 })
    });
    if (!r.result) throw new Error(JSON.stringify(r.error));
    writeFileSync(destino, Buffer.from(r.result.data, "base64"));
};
await cdp("Page.enable");
await cdp("Runtime.enable");

// ==================== 2. Plantillas HTML ====================
const CSS = readFileSync(join(AQUI, "estilo-pdf.css"), "utf8");

const paginaCuerpo = (doc, markdown) => `<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8">
<base href="${pathToFileURL(dirname(doc.md)).href}/">
<style>${CSS}</style>
<script src="https://cdn.jsdelivr.net/npm/marked@12.0.2/marked.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/mermaid@10.9.1/dist/mermaid.min.js"></script>
</head><body>
<nav id="indice"><h1 class="titulo-indice">Contenido</h1><ol></ol></nav>
<main id="contenido"></main>
<script id="fuente" type="text/markdown">${markdown.replace(/<\/script/gi, "<\\/script")}</script>
<script>
const NIVELES = ${JSON.stringify(doc.niveles)};
(async () => {
    // Markdown -> HTML (los bloques mermaid se convierten en <div class="mermaid">)
    const renderer = new marked.Renderer();
    const codigo = renderer.code.bind(renderer);
    renderer.code = (texto, lenguaje) => lenguaje === "mermaid"
        ? '<div class="diagrama"><div class="mermaid">' + texto.replace(/</g, "&lt;") + '</div></div>'
        : codigo(texto, lenguaje);
    const main = document.getElementById("contenido");
    main.innerHTML = marked.parse(document.getElementById("fuente").textContent, { renderer, gfm: true });

    // Recuadros: 💡 consejo, ⚠️ aviso (un recuadro por párrafo)
    main.querySelectorAll("blockquote").forEach((bq) => {
        const parrafos = [...bq.children];
        const grupo = document.createElement("div");
        parrafos.forEach((p) => {
            const t = p.textContent.trim();
            const caja = document.createElement("div");
            caja.className = "recuadro " + (t.startsWith("⚠") ? "recuadro--aviso" : "recuadro--consejo");
            caja.innerHTML = p.outerHTML.replace(/^(<p>)?\\s*(💡|⚠️|⚠)\\s*/u, "$1");
            grupo.appendChild(caja);
        });
        bq.replaceWith(...grupo.childNodes);
    });

    // Figuras numeradas con pie a partir del texto alternativo
    let nFigura = 0;
    main.querySelectorAll("img").forEach((img) => {
        const fig = document.createElement("figure");
        if (img.src.endsWith(".svg")) fig.classList.add("figura-ancha");
        const pie = document.createElement("figcaption");
        pie.textContent = "Figura " + (++nFigura) + ". " + img.alt;
        const padre = img.parentElement;
        fig.appendChild(img.cloneNode());
        fig.appendChild(pie);
        if (padre.tagName === "P" && padre.childNodes.length === 1) padre.replaceWith(fig); else img.replaceWith(fig);
    });

    // Tablas: envolver para aplicar estilo
    main.querySelectorAll("table").forEach((t) => {
        const env = document.createElement("div"); env.className = "tabla";
        t.replaceWith(env); env.appendChild(t);
    });

    // Índice con marcadores invisibles para ubicar la página de cada título
    const ol = document.querySelector("#indice ol");
    const slug = (s) => s.toLowerCase().normalize("NFD").replace(/[\\u0300-\\u036f]/g, "").replace(/[^a-z0-9]+/g, "-");
    main.querySelectorAll("h1,h2,h3,h4").forEach((h) => { h.id = slug(h.childNodes[0].textContent).replace(/^-+|-+$/g, ""); });
    let n = 0;
    main.querySelectorAll("h1,h2,h3").forEach((h) => {
        const nivel = Number(h.tagName[1]);
        if (!NIVELES.includes(nivel)) return;
        const id = "t" + (++n);
        const textoTitulo = h.textContent;
        const marca = document.createElement("span");
        marca.className = "marca"; marca.textContent = "§M" + id + "§";
        h.style.position = "relative"; h.appendChild(marca);
        const li = document.createElement("li");
        li.className = "nivel-" + NIVELES.indexOf(nivel);
        li.innerHTML = '<a href="#' + h.id + '"><span class="texto"></span><span class="puntos"></span><span class="pagina" data-id="' + id + '"></span></a>';
        li.querySelector(".texto").textContent = textoTitulo;
        ol.appendChild(li);
    });
    const fin = document.createElement("span"); fin.className = "marca"; fin.textContent = "§FIN-INDICE§";
    document.getElementById("indice").appendChild(fin);

    // Enlaces internos del documento: apuntar al id generado
    main.querySelectorAll('a[href^="#"]').forEach((a) => {
        const destino = decodeURIComponent(a.getAttribute("href").slice(1));
        const clave = (t) => slug(t).replace(/^-+|-+$/g, "");
        const h = [...main.querySelectorAll("h1,h2,h3,h4")].find((x) => clave(x.childNodes[0].textContent) === clave(destino));
        if (h) a.setAttribute("href", "#" + h.id);
    });

    // Diagramas
    mermaid.initialize({ startOnLoad: false, theme: "base", securityLevel: "loose", fontFamily: "Segoe UI, Arial, sans-serif",
        themeVariables: { primaryColor: "#EFF6FF", primaryBorderColor: "#2563EB", primaryTextColor: "#0F172A",
            lineColor: "#1E3A8A", secondaryColor: "#F1F5F9", tertiaryColor: "#F8FAFC", fontSize: "13px",
            actorBkg: "#EFF6FF", actorBorder: "#1E3A8A", noteBkgColor: "#FEF3C7" } });
    if (document.querySelector(".mermaid")) await mermaid.run({ querySelector: ".mermaid" });

    await Promise.all([...document.images].map((i) => i.complete ? null : new Promise((r) => { i.onload = i.onerror = r; })));
    await document.fonts.ready;
    window.ponerPaginas = (mapa) => {
        document.querySelectorAll(".pagina").forEach((s) => { s.textContent = mapa[s.dataset.id] || ""; });
        document.querySelectorAll(".marca").forEach((m) => m.remove());
    };
    window.listo = true;
})();
</script></body></html>`;

const paginaPortada = (doc, titulo, subtitulo, version) => `<!DOCTYPE html>
<html lang="es"><head><meta charset="utf-8"><style>${CSS}</style></head>
<body class="portada">
<div class="portada__franja"></div>
<div class="portada__contenido">
    <img class="portada__logo" src="${pathToFileURL(LOGO).href}" alt="Khipu">
    <p class="portada__tipo">${doc.tipo}</p>
    <h1 class="portada__titulo">${titulo}</h1>
    <p class="portada__subtitulo">${subtitulo}</p>
    <div class="portada__linea"></div>
    <p class="portada__version">${version}</p>
</div>
<div class="portada__pie">Khipu · Gestor universitario</div>
<script>window.listo = true;</script>
</body></html>`;

// ==================== 3. Generación ====================
const python = (codigo, ...args) => execFileSync("python", ["-I", "-c", codigo, ...args], { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });

const tmp = mkdtempSync(join(tmpdir(), "khipu-docs-"));
for (const doc of DOCUMENTOS) {
    let md = readFileSync(doc.md, "utf8").replace(/\r\n/g, "\n");

    // Portada: título (# …), subtítulo en negrita y línea de versión, hasta el primer ---
    const bloque = md.slice(0, md.indexOf("\n---"));
    const titulo = (bloque.match(/^# (.+)$/m) || [, doc.tipo])[1].replace(/\s+—\s+Khipu$/, "");
    const subtitulo = (bloque.match(/^\*\*(.+)\*\*$/m) || [, ""])[1];
    const version = (bloque.match(/^Versi[oó]n.+$/m) || [""])[0];
    md = md.slice(md.indexOf("\n---") + 4);
    // El índice del .md se reemplaza por uno con números de página
    md = md.replace(/^## Contenido\n[\s\S]*?\n---\n/m, "");

    const htmlCuerpo = join(tmp, "cuerpo.html");
    writeFileSync(htmlCuerpo, paginaCuerpo(doc, md));
    const pie = `<div style="width:100%;font-family:Segoe UI,Arial,sans-serif;font-size:8px;color:#566579;padding:0 0.7in;display:flex;justify-content:space-between;">
        <span>Khipu · ${doc.tipo}</span><span>Página <span class="pageNumber"></span> de <span class="totalPages"></span></span></div>`;

    // Pasada 1: ubicar en qué página cae cada título (con los marcadores invisibles)
    await abrir(htmlCuerpo);
    const pdf1 = join(tmp, "pasada1.pdf");
    await imprimir(pdf1, pie);
    const mapa = JSON.parse(python(`
import sys, json, re
from pypdf import PdfReader
paginas = [p.extract_text() or "" for p in PdfReader(sys.argv[1]).pages]
mapa = {}
for i, t in enumerate(paginas):
    for m in re.findall(r"§M(t\\d+)§", t.replace("\\n", "")):
        mapa.setdefault(m, i + 1)
print(json.dumps(mapa))`, pdf1));

    // Pasada 2: con números de página y sin marcadores
    await evaluar(`window.ponerPaginas(${JSON.stringify(mapa)})`);
    const pdfCuerpo = join(tmp, "cuerpo.pdf");
    await imprimir(pdfCuerpo, pie);

    // Portada sin pie de página
    const htmlPortada = join(tmp, "portada.html");
    writeFileSync(htmlPortada, paginaPortada(doc, titulo, subtitulo, version));
    await abrir(htmlPortada);
    const pdfPortada = join(tmp, "portada.pdf");
    await imprimir(pdfPortada, null);

    const salida = python(`
import sys
from pypdf import PdfWriter, PdfReader
w = PdfWriter()
w.append(sys.argv[1], pages=(0, 1))
w.append(sys.argv[2])
w.add_metadata({"/Title": sys.argv[4], "/Author": "Khipu", "/Subject": sys.argv[5]})
w.write(sys.argv[3])
print(len(PdfReader(sys.argv[3]).pages))`, pdfPortada, pdfCuerpo, doc.pdf, `${doc.tipo} — Khipu`, subtitulo);
    console.log(`${doc.pdf}  (${salida.trim()} páginas, ${Object.keys(mapa).length} títulos en el índice)`);
}

ws.close();
chrome.kill();
await esperar(500);
try { rmSync(tmp, { recursive: true, force: true }); rmSync(perfil, { recursive: true, force: true }); } catch { }
