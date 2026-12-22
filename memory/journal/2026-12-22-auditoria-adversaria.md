# 2026-12-21/22 · C-35 auditoría adversaria → 0.6.0

**Quién e intención.** Saúl Pérez pidió una auditoría adversaria del harness y la ejecutó dentro de GlobalHealth, porque
cree que la mejor forma de probar un harness es mientras se usa. Después: «me interesa que resuelvas todos los puntos
encontrados». Aprobó el plan («plan approved, usa test→impl»).

**Qué se hizo.** La auditoría pasó payloads a los hooks reales en lugar de leer la documentación. Lo que encontró en
0.5.12:
- `Status: APPROVED` lo escribe el agente, y bastaba para abrir la puerta del plan.
- `.claude/` estaba exento: un Write a `profile.env` apagaba los bloqueos.
- Los `blocked_commands` de GlobalHealth estaban muertos en silencio, porque eran strings.
- `git push` a secas en main pasaba, y GitHub no protegía `main`.
- `python -c`, `$g`, los alias y los merges por GraphQL pasaban.
- Había falsos positivos con texto entre comillas.
- `tdd-check` se fiaba del último rojo.
- CI no ejecutaba ninguna puerta del harness.

C-35 responde con:
- un registro de aprobaciones escrito por UserPromptSubmit solo en sesiones atendidas;
- un snapshot por sesión;
- protección de los archivos del manifiesto;
- un `guard-commands` que lee palabras con comillas;
- `pre-commit` y `harness-gates` en CI como red para lo que escribe la shell;
- el aviso de ruleset en `doctor`.

Un `tester` escribió 263 casos solo desde la story y el contrato. Cuatro `implementer` los pusieron en verde.

**Verificación.**
- `check.sh`: 263/263.
- `make checks`: 1979 ok · 2 WRONG (C-12, preexistente, con su entrada en el inbox).
- Rondas: después de cada ticket volví a ejecutar las pruebas yo mismo y comprobé por git que `check.sh` seguía intacto.
- Errores míos durante el trabajo:
  - un `grep -c WRONG` contó etiquetas que contenían la palabra;
  - el `guard-review-brief` de GlobalHealth tomó un brief de implementer por una review, porque nombraba la skill
    (corregido en T6: el trigger es más estrecho).

**Deuda.**
- S1 y S3–S5 quedan fuera a propósito (inbox `2026-12-21-recorte-de-skills`).
- Los rulesets de GitHub los decide Saúl; doctor imprime el comando.
- GlobalHealth necesita su PR de `harness-update` a 0.6.0, `test_config: ["frontend/playwright.config.ts"]` y arreglar
  su `.epe/active` colgado.
- Cualquier plan aprobado antes de 0.6.0 necesita otro «plan approved».
