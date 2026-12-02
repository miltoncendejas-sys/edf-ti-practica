#!/usr/bin/env bash
# Hook PreToolUse (solo Bash): no deja hacer `git commit` sin la auditoría de hoy.
# Recibe por la entrada estándar el JSON de la llamada. Salidas:
#   0  el comando sigue (no es un commit, o el reporte de hoy existe)
#   1  no se pudo revisar (falta node o el JSON no se entiende): avisa y no bloquea
#   2  bloquea el comando; el mensaje de stderr le llega a Claude
set -euo pipefail

raiz="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"

if ! command -v node >/dev/null 2>&1; then
  echo "exige-auditoria: no encuentro node; no pude revisar el comando." >&2
  exit 1
fi

# node lee el JSON y contesta "si" o "no": ¿algún tramo del comando es un git commit?
# Se parte el comando en tramos (&&, ||, ;, |, saltos de línea) y en cada uno se busca
# git y su subcomando, saltando las opciones globales (-c x=y, -C ruta, --git-dir...).
if ! es_commit="$(node -e '
let texto = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (d) => { texto += d; });
process.stdin.on("end", () => {
  let comando;
  try {
    comando = String((JSON.parse(texto).tool_input || {}).command || "");
  } catch (e) {
    process.exit(3);
  }
  const conValor = ["-c", "-C", "--git-dir", "--work-tree", "--namespace", "--config-env"];
  let hay = false;
  for (const tramo of comando.split(/&&|\|\||[;|&\n()]/)) {
    const partes = (tramo.match(/(?:"[^"]*"|\x27[^\x27]*\x27|[^\s"\x27])+/g) || [])
      .map((p) => p.replace(/["\x27]/g, ""));
    let i = 0;
    while (i < partes.length && /^[A-Za-z_][A-Za-z0-9_]*=/.test(partes[i])) i++;
    if (i >= partes.length || !/(^|[\\\/])git(\.exe)?$/.test(partes[i])) continue;
    i++;
    while (i < partes.length && partes[i].startsWith("-")) {
      i += conValor.includes(partes[i]) ? 2 : 1;
    }
    if (partes[i] === "commit") { hay = true; break; }
  }
  process.stdout.write(hay ? "si" : "no");
});
')"; then
  echo "exige-auditoria: no pude leer el JSON de la llamada; no revisé el comando." >&2
  exit 1
fi

[ "$es_commit" = "si" ] || exit 0

hoy="$(date +%Y-%m-%d)"
reporte="reportes/auditoria-$hoy.md"

if [ -f "$raiz/$reporte" ]; then
  exit 0
fi

echo "Commit detenido: falta la auditoría de hoy ($reporte)." >&2
echo "Corre la auditoría diaria (skill auditoria-diaria) y vuelve a intentar el commit." >&2
exit 2
