## C-37: base de datos desechable o persistente, declarada y con bloqueo

**Origin:** GlobalHealth, 2026-12-30: el producto no ha salido de la máquina de Saúl Pérez y el agente escribía
migraciones de corrección. Ajustada ese día con una segunda opinión (otro modelo) que Saúl Pérez pidió seguir.
**Triage:** un cambio de harness (hooks, skills y docs) — 2026-12-30.

### Story

Como Saúl Pérez (autor), quiero declarar si la base de datos de un proyecto se puede borrar, para que el agente corrija
las migraciones originales cuando se puede y no destruya datos cuando no.

### Description

La pregunta no es si la app está desplegada, sino si la migración ya corrió en una base que no se puede borrar (un
staging con datos, el equipo de otra persona, tu propio local con datos reales).

`harness.json → "database": {"stage": "disposable" | "persistent", "migrations": ["backend/app/alembic/versions/"]}`

### Acceptance criteria

**AC1 — La sesión lo sabe**
Given `"stage": "disposable"`,
When arranca una sesión,
Then el hook de inicio dice: corrige la migración original, no escribas migraciones de renombrado o corrección ni
backfills, y pregunta antes de reconstruir una base que tenga datos.

**AC2 — Ante la duda, persistente**
Given `database` sin `stage`, o con `"stage": "beta"`,
When arranca una sesión,
Then avisa, lo trata como `persistent` y dice que se pregunte. Sin la clave `database`, nada cambia.

**AC3 — No se reescribe lo que ya salió**
Given `persistent` y `backend/app/alembic/versions/a1.py` ya está en `main`,
When el agente lo edita,
Then se bloquea en los dos perfiles y se le pide una migración nueva. Una migración que solo existe en su rama sí se
edita, y en `disposable` se edita cualquiera.

**AC4 — Comandos que destruyen**
Given `persistent`,
When el agente corre `alembic downgrade`, `docker compose down -v`, `dropdb` o `php artisan migrate:fresh`,
Then se bloquea en los dos perfiles. En `disposable` pasan.

**AC5 — El agente no cambia la declaración**
Given una sesión que empezó en `persistent`,
When el archivo pasa a `disposable` durante la sesión,
Then los hooks siguen tratándola como `persistent`, y un commit del agente con ese cambio se rechaza. La persona puede
hacerlo desde su terminal.

**AC6 — Explorar, planear y revisar lo respetan**
Given un cambio que añade una columna obligatoria,
When se leen `/epe-1-explore`, `/epe-2-plan`, `/epe-3-execute`, `/epe-4-review`, `/epe-autopilot` y `AGENTS.md`,
Then en `disposable` permiten corregir la migración original sin backfill; en `persistent` piden migración nueva; y
dicen que cambiar la declaración es de la persona. Seguridad y privacidad se exigen igual en ambas.

### Notes

- Fuera: compatibilidad de la API (un teléfono con la app instalada no se arregla por tener la base desechable);
  corregir las migraciones de GlobalHealth; un bloqueo dentro de la app (`alembic/env.py`), que es del proyecto.
- Supuesto: «ya salió» se aproxima con «está en la rama base». No sabe si una migración de tu rama ya corrió en tu
  local con datos reales.
