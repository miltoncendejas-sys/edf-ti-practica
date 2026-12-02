#!/usr/bin/env bash
# Auditoría para el CI: corre la skill auditoria-diaria con claude -p, guarda la
# respuesta en reportes/auditoria.json y decide con el esquema docs/esquema-auditoria.json.
# Uso: ./scripts/auditoria-ci.sh   (claude toma su credencial del entorno; aquí no se lee)
# Salidas:
#   0  sin hallazgos altos
#   1  hay hallazgos altos
#   2  no se pudo auditar (falta una herramienta, claude falló o la respuesta no sirve)
set -euo pipefail

cd "$(dirname "$0")/.."

esquema="docs/esquema-auditoria.json"
salida="reportes/auditoria.json"

no_se_pudo() {
  echo "auditoria-ci: no se pudo auditar: $1" >&2
  exit 2
}

command -v claude >/dev/null 2>&1 || no_se_pudo "falta claude"
command -v node >/dev/null 2>&1 || no_se_pudo "falta node"
[ -f "$esquema" ] || no_se_pudo "falta $esquema"

mkdir -p reportes

if ! claude -p "Usa la skill auditoria-diaria y responde con el resumen." \
  --allowedTools "Read,Grep,Glob,Write,Bash(./scripts/revisa-secretos.sh *),Bash(git status *)" \
  --max-turns 15 \
  --output-format json \
  --json-schema "$(cat "$esquema")" \
  < /dev/null > "$salida"; then
  no_se_pudo "claude terminó con error (revisa $salida)"
fi

# node lee la respuesta y regresa "altos contados total estado".
# "altos" es el número que escribió el modelo; "contados", los hallazgos con severidad alta.
if ! resumen="$(node -e '
const fs = require("fs");
let r;
try {
  r = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
} catch (e) {
  console.error("auditoria-ci: la respuesta de claude no es JSON");
  process.exit(3);
}
const s = r && r.structured_output;
if (!s || !Number.isInteger(s.altos) || s.altos < 0 || !Array.isArray(s.hallazgos)) {
  const motivo = r && r.subtype ? " (" + r.subtype + ")" : "";
  console.error("auditoria-ci: la respuesta no trae structured_output con altos y hallazgos" + motivo);
  process.exit(3);
}
const contados = s.hallazgos.filter((h) => h && h.severidad === "alta").length;
const estado = s.estado === "OK" || s.estado === "HALLAZGOS" ? s.estado : "?";
console.log([s.altos, contados, s.hallazgos.length, estado].join(" "));
' "$salida")"; then
  no_se_pudo "la respuesta no cumple el esquema (revisa $salida)"
fi

# shellcheck disable=SC2086
set -- $resumen
altos="$1"; contados="$2"; total="$3"; estado="$4"

echo "auditoria-ci: estado=$estado altos=$altos hallazgos=$total ($salida)"

# Si el número del modelo y la lista no cuadran, se toma el mayor y se avisa.
if [ "$altos" != "$contados" ]; then
  echo "auditoria-ci: aviso: altos dice $altos, pero la lista trae $contados con severidad alta" >&2
  [ "$contados" -gt "$altos" ] && altos="$contados"
fi

[ "$altos" = "0" ] || { echo "$altos hallazgos altos" >&2; exit 1; }
