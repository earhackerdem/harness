# Antigravity: hooks, subagentes y herramientas, medidos (2026-11-07)

Medido con `agy` 1.5.2 (el CLI de Antigravity) en una carpeta aislada, con hooks que registran cada payload, en entorno
limpio (`env -i HOME PATH`, sin variables de Claude). El IDE comparte el formato de reglas, skills y hooks por proyecto
según su documentación (antigravity.google/docs/{hooks,subagents,rules,mcp}, consultada el mismo día), **pero lo medido
es el CLI**: la prueba en el IDE es la última compuerta de C-29 (`changes/C-29-antigravity-paridad/evidence.md`).

## [MEDIDO] Hooks

| Qué | Resultado |
|---|---|
| Eventos que se disparan | `SessionStart`, `PreToolUse`, `PostToolUse`, `PreInvocation`, `Stop`. **`UserPromptSubmit` no existe** (registrado, nunca se disparó) |
| Dónde corre el comando | cwd = `<raíz>/.agents/` (la carpeta de `hooks.json`), no la raíz. Un comando relativo se resuelve ahí: `python3 ../.claude/hooks/x.py` |
| Raíz del proyecto | `workspacePaths[0]` del payload (no hay `cwd` en el payload ni `CLAUDE_PROJECT_DIR` en el entorno) |
| Entorno del hook | 12 variables; `ANTIGRAVITY_CONVERSATION_ID` está; ninguna de Claude |
| Salida inválida o salida ≠ 0 | **bloquea la herramienta** (falla cerrado): exit 1, exit 2 y texto que no es JSON dieron error de herramienta |
| stdout vacío en `PreToolUse` | equivale a permitir |
| Bloquear | `{"decision":"deny","reason":"…"}` en `PreToolUse` |
| Cambiar los argumentos | `{"decision":"allow","overwrite":{"Prompt":"…"}}`: el modelo y el subagente reciben el valor nuevo |
| Contexto al arrancar | `SessionStart` → `{"injectSteps":[{"systemMessage":{"systemMessage":"…"}}]}`; el agente y los subagentes lo ven |
| Contexto en cada turno | `PreInvocation` con la misma forma `systemMessage`. **`ephemeralMessage` no llegó al modelo.** `PreInvocation` número 0 trae `lastUserInput` |
| `PostToolUse` | no puede inyectar nada |
| `Stop` | `{"decision":"continue","reason":"…"}` mantiene al agente trabajando y le entrega el `reason`; también en subagentes. Se dispara con `fullyIdle:false` mientras un subagente corre y otra vez con `fullyIdle:true` |

## [MEDIDO] Herramientas

Nombres reales que llegan a los hooks: `run_command` (`CommandLine`), `write_file` (`Path`, `Content`, `Overwrite`),
`read_file` (`Path`), `invoke_subagent` (`TypeName`, `Role`, `Prompt`), `send_message`. La documentación habla de
`write_to_file` y `replace_file_content` (`TargetFile`): no aparecieron en el CLI. **[BINARIO DEL IDE]**
`Antigravity IDE.app` nombra `edit_file`, `write_file`, `write_to_file`, `replace_file_content`,
`multi_replace_file_content` (y `sed_file`, `notebook_edit`): el adaptador acepta todos.

## [MEDIDO] Subagentes

`.agents/agents/<nombre>.md` con `name`, `description`, `tools`, `model` se carga y corre. El hook de un subagente se
dispara con su propio `conversationId` y **sin rol** en el payload. El padre lo nombra en `invoke_subagent.TypeName`; con
`overwrite` se antepone `[[HARNESS_ROLE=<TypeName>]]` al prompt y el hijo lo recibe como mensaje de sistema
(`source: SYSTEM`, `[Message] … sender=<padre> … content=[[HARNESS_ROLE=x]]`) en las primeras líneas de su
`transcriptPath`, de donde su propio hook lo lee. Un marcador escrito por el modelo es `source: MODEL` y no cuenta.

## [MEDIDO] El campo `tools` de un subagente

- Sin `tools`: el subagente **no tiene ninguna herramienta** (ni shell).
- Un nombre que no está en el registro hace que **no arranque**: `unknown component: tool "grep" not found in registry` (`grep` y
  `glob` no existen).
- Dos alias de la misma capacidad hacen que **no arranque**: `tool name conflict: multiple tools resolved with name "read_file"`
  (`read_file` = `view_file`; `write_file` = `write_to_file`…). Una sola por capacidad.
- Arranca y funciona con: `view_file, list_dir, grep_search, find_by_name, replace_file_content, write_to_file, run_command,
  command_status` (corrida real, el `tester` generado ejecutó `echo hola`).

## No medido

- La herramienta de edición en sitio en el CLI (el agente prefirió `write_file`).
- Subagente en worktree aislado.
- Hooks por proyecto **dentro del IDE** (no del CLI).
- Un `.agents/mcp_config.json` de proyecto (`agy mcp list` dice «No MCP servers configured»; no se escribió uno para probar).
- `multi_replace_file_content` y `send_command_input` dentro de `tools` (el generador no los lista).
