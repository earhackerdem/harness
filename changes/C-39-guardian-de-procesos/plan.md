# Plan: C-39-guardian-de-procesos

Status: APPROVED
Date: 2026-12-31 · Approved by: Saúl Pérez (author), por chat: «sí, aplica la propuesta junto con el guardián de
procesos». Aprobó la propuesta; este archivo lo escribió el agente después y no se le mostró.
Screens: none — el harness no tiene pantallas

## Goal
AC1 a AC5 de `story.md`.

## Scope / Out of scope
- In: regla de procesos en `guard-commands.py`; los dos huecos en `CLEARS_AGENT`; `setsid` y las opciones de `sudo`
  en `_strip`; docs; 0.9.0. `_fed` y `_nested` de C-37 quedan como en `main` (recorte pedido tras la revisión).
- Out: lo listado en las notas de la historia.

## Design
- La regla de procesos usa el lector de comandos que ya existe (`_scan`), así ve `bash -c`, `eval` y `$( )`.
- Un `kill` con destino calculado solo se bloquea si ese destino **sale** de un listado, no por haber un `ps` al lado.
- Los `$( )` entre comillas dobles se leen solo para la regla de procesos.

## Affected decisions
D4: otro caso en que `autonomous` bloquea.

## Test plan
| AC | Test |
|---|---|
| AC1–AC5 | `check.sh`: el hook real alimentado con payloads en un repo temporal, dos perfiles |

## Gate that closes the work
`check.sh` de C-39, `make checks`, `make doctor`, `make skills-check`, CI del PR.
