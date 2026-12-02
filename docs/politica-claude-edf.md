# Política de uso de Claude Code en TI de EDF

**Estado:** borrador, sin aprobar. **Aplica a:** el equipo de TI y sus repositorios.
**Responsable de la política:** [pendiente]. **Revisión:** [pendiente: cada cuánto].
Lo marcado [pendiente] no está decidido; mientras tanto vale la opción más restrictiva.

## 1. Datos que nunca
- **Credenciales:** archivos `.env*`, `llaves/`, `~/.ssh/`, tokens y contraseñas. Claude no los lee,
  y nadie los pega en un prompt ni los escribe dentro de un comando. Se puede decir el nombre de
  una variable, nunca su valor.
- **Salidas:** scripts, reportes y bitácoras dicen ruta, línea y tipo; jamás el valor del secreto.
- **Datos personales y de producción** (clientes, colaboradores, bases reales): [pendiente: lista
  por tipo de dato]. Hasta decidirlo, no entran a Claude; se practica con datos ficticios.
- **Si un secreto se expuso:** se cambia de inmediato y se avisa a [pendiente].

## 2. Modos permitidos
- **Normal (pregunta antes de actuar) y plan:** permitidos. Plan primero en todo cambio a scripts,
  configuración o infraestructura.
- **Aceptar ediciones sin preguntar:** [pendiente]. **Automático:** [pendiente].
- **Saltarse los permisos (`bypassPermissions`):** prohibido, sin excepciones.
- **Sin interacción (`claude -p`):** solo en el CI, con `--allowedTools` explícito y `--max-turns`.
- **Reglas fijas:** se niega leer secretos, `sudo`, `rm -rf`, `iptables`/`ufw` y los comandos de
  Docker que borran datos. Se pregunta antes de `git push`, `docker`, `systemctl` y `ssh`.

## 3. Quién aprueba un MCP o un hook
- Entran por solicitud de cambios al repositorio (`.mcp.json`, `.claude/settings.json`,
  `.claude/hooks/`) y los aprueba una persona distinta de quien los escribió: [pendiente: rol].
  El subagente `revisor` ayuda, no sustituye esa aprobación.
- **Un MCP se aprueba si:** es de solo lectura, usa una cuenta de mínimo privilegio, toma su
  credencial de una variable de entorno, fija sus versiones y trae pruebas.
- **Un hook se aprueba si:** es un script versionado, no imprime secretos y se probó con casos que
  bloquean y casos que dejan pasar.
- **MCP de terceros (por URL) y plugins fuera del marketplace del equipo:** [pendiente]; hoy, no.

## 4. Qué se registra y dónde
| Qué | Dónde | Se versiona |
|---|---|---|
| Cada herramienta usada: fecha, usuario, sesión, herramienta y objetivo, sin el resultado | `bitacora/claude-AAAA-MM-DD.jsonl` (hook `bitacora.sh`) | No |
| Auditoría del día; sin ella no hay commit (hook `exige-auditoria.sh`) | `reportes/auditoria-AAAA-MM-DD.md` | No |
| Auditoría del CI | `reportes/auditoria.json`, como artefacto de la corrida | No |
| Decisiones técnicas y cambios | `docs/decisiones.md` y el historial de git | Sí |

Cuánto se conservan la bitácora y los reportes, y si se concentran en un solo lugar: [pendiente].

## 5. Qué recibe una persona nueva el primer día
1. Cuenta y licencia: [pendiente: tipo de plan y quién la asigna].
2. Claude Code, Git Bash (en Windows) y Node instalados, con la configuración administrada del equipo.
3. Acceso de lectura al repositorio y su propio fork; esta política y el `CLAUDE.md`.
4. El plugin `edf-ti` (skill `reporte-incidente` y subagente `auditor`).
5. El ejercicio de entrada: la Sesión 1 del repositorio de práctica.
6. Sin acceso a producción ni a secretos reales. Cuándo se le da: [pendiente].

## 6. Uso y modelos
- **Para qué:** explicar código, escribir y revisar scripts, diagnosticar con logs, redactar reportes
  y auditar el repositorio. Las decisiones y las aprobaciones son de personas.
- **Todo cambio:** en una rama, con `./scripts/revisa-secretos.sh` antes del commit, la auditoría
  del día hecha y revisión de otra persona. Nunca commit directo a `main`.
- **Modelos:** el menor para tareas mecánicas y subagentes (el `auditor` usa `haiku`). Lista de
  modelos permitidos y cuál se fija en el CI: [pendiente].
- **Gasto:** tope por persona y por corrida del CI: [pendiente]. Referencia: una auditoría del CI
  con el modelo por defecto costó cerca de 0.93 USD.

## Borrador de `managed-settings.json`
Va en `C:\Program Files\ClaudeCode\` (Windows), `/etc/claude-code/` (Linux) o
`/Library/Application Support/ClaudeCode/` (macOS). Lo que niega no se puede anular desde un proyecto.

```json
{
  "permissions": {
    "defaultMode": "default",
    "disableBypassPermissionsMode": "disable",
    "deny": [
      "Read(**/.env)",
      "Read(**/.env.*)",
      "Read(**/llaves/**)",
      "Read(~/.ssh/**)",
      "Bash(cat .env*)",
      "Bash(rm -rf *)",
      "Bash(sudo *)",
      "Bash(iptables *)",
      "Bash(ufw *)",
      "Bash(docker compose down -v*)",
      "Bash(docker volume rm *)",
      "Bash(docker system prune*)"
    ],
    "ask": [
      "Bash(git push *)",
      "Bash(docker *)",
      "Bash(systemctl *)",
      "Bash(ssh *)"
    ]
  },
  "enableAllProjectMcpServers": false,
  "allowManagedMcpServersOnly": true,
  "allowedMcpServers": [
    { "serverCommand": ["node", "herramientas/mcp-inventario/index.js"] }
  ],
  "companyAnnouncements": [
    "Uso sujeto a docs/politica-claude-edf.md: sin credenciales ni datos reales en los prompts."
  ]
}
```

Fuera del borrador hasta decidirse, con la clave que lo aplicaría: modo automático
(`disableAutoMode`), modelos (`availableModels`), marketplace del equipo (`strictKnownMarketplaces`),
días que se conservan las sesiones (`cleanupPeriodDays`), solo hooks administrados
(`allowManagedHooksOnly`) y registro central (variables `OTEL_*` en `env`): todos [pendiente].
