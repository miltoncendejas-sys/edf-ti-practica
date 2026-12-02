#!/usr/bin/env bash
# Hook UserPromptSubmit: detiene el prompt si trae algo con forma de RFC.
# Un RFC es un dato personal: no debe salir de la máquina dentro de un prompt.
# Recibe por la entrada estándar el JSON del envío (el texto viene en "prompt"). Salidas:
#   0  el prompt sigue
#   1  no se pudo revisar (falta node o el JSON no se entiende): avisa y no bloquea
#   2  detiene el prompt; el mensaje de stderr se le muestra a la persona
# El mensaje nunca repite el RFC encontrado.
set -u

if ! command -v node >/dev/null 2>&1; then
  echo "bloquea-rfc: no encuentro node; no pude revisar el prompt." >&2
  exit 1
fi

# node contesta cuántos RFC encontró. Forma que busca:
#   3 letras (persona moral) o 4 (persona física), fecha AAMMDD válida y 3 de homoclave,
#   pegado o separado con guiones o espacios, en mayúsculas o minúsculas.
# Exige que el mes y el día existan para no confundirlo con cualquier clave de 13 caracteres.
if ! cuantos="$(node -e '
let texto = "";
process.stdin.setEncoding("utf8");
process.stdin.on("data", (d) => { texto += d; });
process.stdin.on("end", () => {
  let prompt;
  try { prompt = String(JSON.parse(texto).prompt || ""); } catch (e) { process.exit(3); }
  const rfc = /(?<![A-Za-z0-9Ññ&])[A-Za-zÑñ&]{3,4}[- ]?[0-9]{2}(?:0[1-9]|1[0-2])(?:0[1-9]|[12][0-9]|3[01])[- ]?[A-Za-z0-9]{3}(?![A-Za-z0-9])/g;
  process.stdout.write(String((prompt.match(rfc) || []).length));
});
' 2>/dev/null)"; then
  echo "bloquea-rfc: no pude leer el JSON del envío; no revisé el prompt." >&2
  exit 1
fi

[ "${cuantos:-0}" != "0" ] || exit 0

echo "Prompt detenido: trae $cuantos dato(s) con forma de RFC." >&2
echo "Quita el RFC o cámbialo por uno ficticio y vuelve a enviarlo." >&2
exit 2
