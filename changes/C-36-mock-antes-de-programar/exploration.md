# Exploration — C-36

| AC | Cobertura | Evidencia |
|---|---|---|
| AC1, AC2, AC4 | ❌ | `.claude/hooks/gate-plan.py`: una sola regla (`plan_approved`) para todo `code`; autónomo solo avisa |
| AC3 | 🟡 | `approvals.py` ya registra las palabras de la persona (`plan`, `delegation`, `statement`); falta `mock`. `scripts/mock-feedback.py --aprobar-app` acepta el nombre que le pasen |
| AC5 | ✅ | la clave `mock` no existe hoy: el comportamiento sin ella es el actual |
| AC6 | 🟡 | `scripts/precommit-gate.py` usa `plan_approved`, la misma copia de la regla |
| AC7 | ❌ | `.agents/skills/epe-2-plan/SKILL.md` § Prototype gate pide HTML; `docs/mock-in-app.md` no está enlazado desde ahí |
| AC8 | 🟡 | `mock-feedback.py` ya calcula la huella de `codigo` (`huella_codigo`, `aprobaciones`); solo `track-check` la mira |

Límite que se hereda: la puerta de edición no ve Bash (lo cubre el `pre-commit`, si está instalado con
`make install-hooks`), y una línea del registro falsificada por shell la abriría (declarado en C-35).
