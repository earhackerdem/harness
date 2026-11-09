# 2026-11-07 — antigravity-permisos (0.5.10)

**Who:** Saúl Pérez (arquitecto) vio en el IDE que Antigravity pedía permiso para cada `just` y `docker compose exec`, y pidió el equivalente del `.json` de Claude.
**Verificado [MEDIDO]:** el IDE guarda las reglas en `~/.gemini/config/config.json` (`globalPermissionGrants.allow`, con la forma `command(just)`); el CLI en `~/.gemini/antigravity-cli/settings.json` (documentado). No hay archivo por proyecto dentro del repo.
**Hecho:** `scripts/antigravity-permisos.py` y la receta `make antigravity-permisos`; `changes/C-31-antigravity-permisos/check.sh` (11 casos, solo archivos temporales).
**No medido:** que el IDE entienda `command(regex:…)` (está documentado para el CLI); que Turbo respete la negativa de los hooks.
