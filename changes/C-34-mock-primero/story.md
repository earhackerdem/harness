# C-34 · mock primero y mock en la app, al template

Triage: harness, una cosecha. **Origin:** `memory/meta-improvements/` de GlobalHealth (2026-12-08 «mock-primero al
template», 2026-12-17 «mock en la app», y el fix `3d88d5f` de skills-check). Probado allí: PR #51 y PR #53.

- AC1. Given un mock HTML con `data-seccion`, When corre `make mock-feedback FILE=…`, Then la página lleva la capa de revisión (feedback por sección, orden de captura, origen de datos) y volver a correrla no invalida una aprobación; cambiar una pantalla sí.
- AC2. Given un mock aprobado con `make mock-aprobar … APROBADO_POR="<nombre>"`, When corre `make track-check` en el carril `mvp`, Then pide un mock aprobado, y avisa si cambió después de su aprobación. Un nombre exportado en el entorno no es una aprobación.
- AC3. Given una pantalla de la app real descrita por un `REVISION.json`, When corre `--capa-app` y `--aprobar-app`, Then la capa sale y la aprobación guarda commit, screenshots y la huella de los archivos de `codigo`.
- AC4. Given un `make x` citado por una skill y definido en `project.mk`, When corre `skills-check`, Then no es un error (`3d88d5f`).
- AC5. `docs/mock-in-app.md` documenta la forma, el orden mock → aprobación → backend y las lecciones del primer intento; `docs/tracks.md` y `/product-discovery` la enlazan y piden el mock catálogos primero con `data-seccion`.

Fuera de alcance: el middleware de Vite/MSW de GlobalHealth (es del stack del proyecto; aquí queda como receta), su
`build-check.py` (cadenas del proyecto) y los targets `front-mock`/`mock-aprobar-app` (viven en su `project.mk`).
