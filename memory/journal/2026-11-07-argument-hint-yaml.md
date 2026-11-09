# 2026-11-07 — argument-hint inválido en dos skills (0.5.9)

**Who:** Saúl Pérez (arquitecto) corrió el humo de Antigravity en el IDE y vio «2 customizations failed to load»: `epe-2-plan` y `epe-3-execute`, «yaml: line 2: did not find expected key». Una sesión de Claude Sonnet 5.5 lo arregló.
**Causa [VERIFICADO]:** `argument-hint: [change path…] · "plan approved"…` y `[…] [phase N…]` son un `[..]` seguido de más texto: YAML inválido (Ruby/Psych lo rechaza igual). Claude Code lo toleraba; Antigravity lee el frontmatter con un parser estricto en ese campo.
**Arreglo:** las dos líneas entre comillas simples; `scripts/skills-check.py` rechaza `argument-hint` que empiece con `[` y siga después del `]`. Probado: sin el arreglo, 2 errores; con él, 0.
**No medido:** las descripciones largas con `: ` dentro tampoco son YAML estricto (Psych falla en 13 archivos) y Antigravity las cargó igual; no se tocan.
