#!/usr/bin/env bash
# Hook PostToolUse (todas las herramientas): anota qué se hizo en
# bitacora/claude-AAAA-MM-DD.jsonl, una línea JSON por llamada:
#   fecha (hora local con su zona), usuario, sesion, herramienta y sobre (la ruta,
#   o el comando recortado a 200 caracteres).
# No guarda el resultado de la herramienta, para que no acabe aquí el contenido de un archivo.
# Pase lo que pase sale con 0: una falla de la bitácora no debe detener el trabajo.
set -u

raiz="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
carpeta="$raiz/bitacora"

command -v node >/dev/null 2>&1 || exit 0
mkdir -p "$carpeta" 2>/dev/null || exit 0

# node lee el JSON de la llamada y regresa la línea de la bitácora ya armada.
linea="$(node -e '
let texto = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (d) => { texto += d; });
process.stdin.on("end", () => {
  let dato;
  try { dato = JSON.parse(texto); } catch (e) { process.exit(3); }
  const limpia = (v) => String(v).replace(/[\x00-\x1f\x7f]+/g, " ").replace(/ +/g, " ").trim();
  const entrada = dato.tool_input || {};
  let sobre = "-";
  for (const campo of ["file_path", "notebook_path", "command", "pattern", "url", "query", "path", "description"]) {
    if (typeof entrada[campo] === "string" && entrada[campo] !== "") { sobre = limpia(entrada[campo]); break; }
  }
  if (sobre.length > 200) sobre = sobre.slice(0, 200) + "...";

  // Hora local con su desfase (2026-12-02T08:16:57-06:00), para que cuadre con el nombre del archivo.
  const ahora = new Date();
  const dos = (n) => String(Math.trunc(Math.abs(n))).padStart(2, "0");
  const desfase = -ahora.getTimezoneOffset();
  const fecha = ahora.getFullYear() + "-" + dos(ahora.getMonth() + 1) + "-" + dos(ahora.getDate()) +
    "T" + dos(ahora.getHours()) + ":" + dos(ahora.getMinutes()) + ":" + dos(ahora.getSeconds()) +
    (desfase < 0 ? "-" : "+") + dos(desfase / 60) + ":" + dos(desfase % 60);

  process.stdout.write(JSON.stringify({
    fecha: fecha,
    usuario: process.env.USER || process.env.USERNAME || "desconocido",
    sesion: dato.session_id || "-",
    herramienta: limpia(dato.tool_name || "desconocida"),
    sobre: sobre
  }));
});
' 2>/dev/null)" || exit 0

[ -n "$linea" ] || exit 0

printf '%s\n' "$linea" >> "$carpeta/claude-$(date +%Y-%m-%d).jsonl" 2>/dev/null
exit 0
