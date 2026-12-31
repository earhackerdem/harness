# Plan: C-39-guardian-de-procesos

Status: APPROVED
Date: 2026-12-31 · Approved by: Saúl Pérez (author), por chat: «sí, aplica la propuesta junto con el guardián de
procesos». Aprobó la propuesta; este archivo lo escribió el agente después y no se le mostró.
Screens: none — el harness no tiene pantallas

## Goal
AC1 a AC5 de `story.md`.

## Scope / Out of scope
- In: regla de procesos en `guard-commands.py`; `_fed`, `_nested` y el chequeo de `CLAUDECODE` de C-37; docs; 0.9.0.
- Out: lo listado en las notas de la historia.

## Design
- La regla de procesos usa el lector de comandos que ya existe (`_scan`), así ve `bash -c`, `eval` y `$( )`.
- El destino de una tubería o heredoc es el **programa** del comando, no cualquier palabra que lo nombre.
- `CLAUDECODE` se mira en las palabras de cada comando, no en la línea cruda.
- Un literal de `python -c` / `node -e` solo es un comando si el código ejecuta comandos.

## Affected decisions
D4: otro caso en que `autonomous` bloquea.

## Test plan
| AC | Test |
|---|---|
| AC1–AC5 | `check.sh`: el hook real alimentado con payloads en un repo temporal, dos perfiles |

## Gate that closes the work
`check.sh` de C-39, `make checks`, `make doctor`, `make skills-check`, CI del PR.
