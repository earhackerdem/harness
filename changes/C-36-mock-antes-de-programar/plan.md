# Plan — C-36-mock-antes-de-programar

Status: APPROVED
Date: 2026-12-30 · Approved by: Saúl Pérez (author) on 2026-12-30, por chat: «si es suficiente aclaracion de acuerdo»

## Goal
En un proyecto con `harness.json → mock`, ningún `code` fuera de las pantallas se edita ni se commitea hasta que la
persona aprueba el mock, en los dos perfiles.

## Scope / Out of scope
- In: la clave `mock`, el registro `mock`, la regla en la puerta y el pre-commit, el vencimiento al cierre, skills y
  docs, 0.7.0.
- Out: `stage`; actualizar GlobalHealth; el middleware del mock de cada stack.

## Design
- `harness.json → "mock": {"paths": [...]}`: prefijos de pantalla y de datos simulados. Sin la clave, nada cambia.
- El plan declara `Screens: <ruta al REVISION.json>` o `Screens: none — <motivo>`. Entra en el hash del plan, así que
  la persona aprueba también esa declaración.
- Una sola función `mock_gate(rel, ...)` en `_approvals.py`, usada por `gate-plan.py` y `precommit-gate.py`. Orden:
  primero la puerta del mock (bloquea siempre), después la del plan (según perfil).
- En fase de mock, `mock.paths` se edita sin plan aprobado en ambos perfiles.
- `approvals.py` registra `{kind: "mock", change, slug, huella}` cuando el prompt dice «apruebo el mock <slug>» o
  «I approve mock <slug>» (el texto que ya copia la capa de revisión). El slug debe ser el del `REVISION.json`
  declarado. La delegación del autopilot no lo crea.
- Descartado: abrir la puerta con el `<slug>.aprobado.md`, porque lo puede escribir el agente.
- El registro abre la fase siguiente y no se cierra por cambios posteriores (al conectar el backend se toca la
  pantalla). `validation-check` avisa, sin fallar, qué archivos de `codigo` cambiaron (el registro guarda el hash de
  cada uno).
- «sin mock» / «without mock», como línea propia o al final de una frase: registro `mock-waiver` del cambio activo;
  en un `/epe-autopilot` marca la delegación con `sin_mock`.
- La aprobación vale por slug del mock **y** nombre de la carpeta del cambio, también archivada.

## Interface contract
- `harness.json → mock.paths: string[]`.
- Línea del plan: `^Screens:\s*(none\b.*|\S+\.json)$`.
- Registro: `{"kind":"mock","ts","session","change","slug","files":{ruta: sha256}}` y `{"kind":"mock-waiver","ts","session","change"}`.
- Mensajes: `BLOCKED (mock gate). <motivo>`, donde el motivo nombra qué falta (`Screens:` o «apruebo el mock <slug>»).

## Files to touch and citer inventory
| File | What changes | Who cites it |
|---|---|---|
| `.claude/hooks/_approvals.py`, `approvals.py`, `gate-plan.py` | regla y registro | CLAUDE.md (tabla), docs/ides.md |
| `scripts/precommit-gate.py`, `scripts/validation-check.py` | la misma regla; vencimiento | Makefile, CI |
| `.agents/skills/epe-2-plan`, `epe-autopilot`; `scripts/openspec-engine.sh` | mock en la app, `Screens:` | AGENTS.md |
| `templates/development/plan.md`, `AGENTS.md`, `CLAUDE.md`, `docs/mock-in-app.md` | instrucciones | proyectos vía update |
| `VERSION`, `harness.json`, `changelog.d/`, `memory/meta-improvements/` | 0.7.0 y veredicto | `harness-update` |

## Affected decisions in `memory/decisions/`
La de las puertas de C-35 se enmienda: una puerta que bloquea también en autónomo.

## Tickets
| ID | Type | Description | AC covered | Execution |
|---|---|---|---|---|
| T1 | development | registro `mock`, `mock_gate`, gate-plan y pre-commit | AC1–AC6, AC9 | single (los hooks de la sesión son de otro repo: sin agentes) |
| T2 | development | aviso de pantallas cambiadas en `validation-check` | AC8 | single |
| T3 | docs | skills, plantillas, AGENTS, CLAUDE, docs, 0.7.0 | AC7 | single |

## Test plan (one row per AC, mandatory)
| AC | Test |
|---|---|
| AC1–AC4 | `changes/C-36-*/check.sh`: payloads a los hooks reales en un repo temporal, en los dos perfiles |
| AC5 | los `check.sh` existentes de las puertas (C-10, C-29, C-35) en verde sin cambios |
| AC6 | `check.sh`: índice con código escrito por shell, `precommit-gate.py` |
| AC7 | `check.sh`: grep de las cuatro fuentes; `make skills-check` |
| AC8 | `check.sh`: aprobar, cambiar un archivo, `validation-check` avisa y no falla |
| AC9 | `check.sh`: prompt «sin mock», payload a `gate-plan` |

## Risks and regressions
- Un cambio de puro backend queda bloqueado hasta escribir `Screens: none`: es una línea, y el mensaje la dice.
- El agente puede poner `Screens: none` en falso: la persona lo ve al aprobar, y tocar pantallas queda bloqueado.
- Sin cambio activo no hay puerta de mock: en autónomo se puede saltar así. Declarado en CLAUDE.md.

## Gate that closes the work
`check.sh` de C-36 y los de las puertas en verde, `make doctor`, `make skills-check`, `make tdd-check`, CI del PR.

## Delivery phases
1. T1 · 2. T2 · 3. T3
