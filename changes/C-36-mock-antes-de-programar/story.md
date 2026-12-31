## C-36: el mock se aprueba antes de programar, y lo exige una puerta

**Origin:** GlobalHealth, 2026-12-30: el agente siguió `/epe-2-plan`, generó un HTML suelto y no el mock en la app.
**Triage:** un cambio de harness (gates, skills y docs) — 2026-12-30.

### Story

Como Saúl Pérez (autor), quiero que en un producto con frontend el mock se haga en la app y que nada más se programe
hasta que yo lo apruebe, para no depender de que el agente recuerde el flujo.

### Description

Hoy `docs/mock-in-app.md` describe el mock en la app, pero `/epe-2-plan` sigue pidiendo un HTML. Además la puerta del
plan no distingue el mock: en supervisado bloquea la pantalla simulada (es `code` sin plan aprobado) y en autónomo
solo avisa de todo. La puerta del mock bloquea en los dos perfiles (decisión de Saúl Pérez, 2026-12-30).

Ejemplo: `harness.json` con `"mock": {"paths": ["frontend/"]}` y `"code": ["frontend/", "backend/"]`.

### Acceptance criteria

**AC1 — Fase de mock**
Given un cambio activo cuyo plan dice `Screens: frontend/mock/revision-x.json`, sin mock aprobado,
When el agente edita `frontend/src/a.tsx` y luego `backend/a.py`,
Then la primera edición pasa sin plan aprobado y la segunda se bloquea, en supervisado y en autónomo.

**AC2 — «Plan aprobado» no basta**
Given el mismo cambio y la persona escribe «plan aprobado»,
When el agente edita `backend/a.py`,
Then se bloquea y el mensaje dice que falta aprobar el mock.

**AC3 — La aprobación es de la persona**
Given el mismo cambio con el plan aprobado,
When la persona escribe «Apruebo el mock x»,
Then `backend/a.py` se puede editar; `make mock-aprobar-app` corrido por el agente, sin esas palabras, no lo abre.

**AC4 — El plan declara las pantallas**
Given un cambio cuyo plan no tiene línea `Screens:`,
When el agente edita `code`,
Then se bloquea y se le pide declararla. Con `Screens: none — <motivo>` rige la puerta de siempre, y editar bajo
`mock.paths` se bloquea por contradecir el plan.

**AC5 — Sin la clave, nada cambia**
Given un proyecto sin `harness.json → mock`,
When corre la suite actual de las puertas,
Then se comporta igual que en 0.6.0.

**AC6 — Lo escrito por Bash**
Given el cambio de AC1 con `backend/a.py` escrito por un heredoc y en el índice,
When corre el `pre-commit`,
Then sale 1 en los dos perfiles.

**AC7 — Las instrucciones dicen lo mismo**
Given un proyecto generado del template,
When se leen `/epe-2-plan`, la plantilla de design de OpenSpec, `/epe-autopilot` y `AGENTS.md`,
Then piden el mock en la app antes de programar cuando hay frontend; el autopilot para **una vez**, presentando
juntos el mock, el plan técnico y las specs, y después solo para ante un cambio drástico (arquitectura, dependencia
o servicio nuevo, datos existentes que se migran distinto o se pierden, seguridad o privacidad, o un cambio en lo
aprobado: flujo, campo o criterio).

**AC8 — Cambiar la pantalla después no detiene**
Given un mock aprobado y después cambia `frontend/src/a.tsx`, que está en su `codigo`,
When corre `make validation-check`,
Then no falla por eso y avisa «screens changed since the mock was approved» con `frontend/src/a.tsx`, para que el PR
lo liste con captura de antes y después.

**AC9 — La persona puede saltar el mock**
Given el cambio de AC1 y la persona escribe «sin mock» (o termina con ello su `/epe-autopilot …`),
When el agente edita `backend/a.py`,
Then la puerta del mock no bloquea y rige la puerta del plan de siempre.

### Notes

- Fuera: `stage: pre-release | released` (story siguiente) y actualizar GlobalHealth.
- Supuesto: sin cambio activo (un typo, el fix corto) la puerta del mock no aplica; rige lo de hoy.
- Acordado con Saúl Pérez (2026-12-30): `/epe-autopilot` no puede delegar la aprobación del mock; para una sola
  vez y sigue solo. Los cambios técnicos no lo detienen salvo los drásticos (AC7).
