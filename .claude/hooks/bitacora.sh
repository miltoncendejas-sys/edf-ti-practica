#!/usr/bin/env bash
# Hook PostToolUse (todas las herramientas): anota qué se hizo en bitacora/AAAA-MM-DD.log.
# Una línea por llamada: hora, herramienta y objetivo (la ruta, o el comando recortado).
# No guarda el resultado de la herramienta, para que no acabe aquí el contenido de un archivo.
# Pase lo que pase sale con 0: una falla de la bitácora no debe detener el trabajo.
set -u

raiz="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
carpeta="$raiz/bitacora"

command -v node >/dev/null 2>&1 || exit 0
mkdir -p "$carpeta" 2>/dev/null || exit 0

# node lee el JSON y regresa "herramienta<TAB>objetivo", todo en una sola línea.
linea="$(node -e '
let texto = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (d) => { texto += d; });
process.stdin.on("end", () => {
  let dato;
  try { dato = JSON.parse(texto); } catch (e) { process.exit(3); }
  const limpia = (v) => String(v).replace(/[\x00-\x1f\x7f]+/g, " ").replace(/ +/g, " ").trim();
  const entrada = dato.tool_input || {};
  const herramienta = limpia(dato.tool_name || "desconocida");
  let objetivo = "-";
  for (const campo of ["file_path", "notebook_path", "command", "pattern", "url", "query", "path", "description"]) {
    if (typeof entrada[campo] === "string" && entrada[campo] !== "") { objetivo = limpia(entrada[campo]); break; }
  }
  if (objetivo.length > 200) objetivo = objetivo.slice(0, 200) + "...";
  process.stdout.write(herramienta + "\t" + objetivo);
});
' 2>/dev/null)" || exit 0

[ -n "$linea" ] || exit 0

printf '%s\t%s\n' "$(date +%H:%M:%S)" "$linea" >> "$carpeta/$(date +%Y-%m-%d).log" 2>/dev/null
exit 0
