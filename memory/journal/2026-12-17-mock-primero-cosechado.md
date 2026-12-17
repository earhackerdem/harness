# 2026-12-17 · C-34 mock primero, cosechado

Saúl Pérez pidió llevar el flujo al harness madre. El delta de GlobalHealth contra el template eran 7 archivos
(`mock-feedback.py` y su prueba, `track.py`, `design-prompt.py`, `skills-check.py`, `product-discovery`, `tracks.md`);
se copiaron tal cual, más los targets `mock-feedback` y `mock-aprobar` en el Makefile.
No se llevó el middleware de Vite/MSW, su `build-check.py` ni `front-mock`: son del stack de ese proyecto; quedan como
receta en `docs/mock-in-app.md`. El fixture «mvp ready» de C-21 ahora trae un mock aprobado.
`--aprobar-app` llama a `frontend/mock/screenshots.mjs` en el proyecto: lo documenta la receta.
