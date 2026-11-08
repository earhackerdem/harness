---
date: 2026-11-08
---
# Adaptador de Antigravity con tester independiente (C-33)

Saúl Pérez (arquitecto) pidió medir primero en Claude el proceso no confirmista. Un `tester` sin ver el código escribió 126 pruebas
de caja negra del adaptador desde un contrato mío. Salió con 5 fallos: un hook con exit ≠ 0 y JSON de `deny` sí denegaba (2) y tres
silencios (hook que muere sin salida ×2, stdin inválido). Arreglé el adaptador (2 ediciones en `run_hook` y `main`); 126 verdes y C-29 verde.
`make mutation`: 314 mutantes, 86,0 % bruto, 91,7 % sin texto (144/157). Triaje: 6 equivalentes, 4 huecos de mi contrato
(`notebook_edit`, `session_id` por omisión, regex inválida en matcher), 3 débiles por falla abierta (raíz sin `workspacePaths`,
`settings.json` roto). Sesgo declarado: el contrato lo escribí yo después de conocer los huecos de C-29. Detalle: `memory/research/mutacion-linea-base.md`.
