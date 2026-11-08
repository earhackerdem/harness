# C-33 · el adaptador de Antigravity probado por un tester independiente

Triage: harness, una prueba de método. **Origin:** `memory/research/mutacion-linea-base.md` (los huecos de C-29).

- AC1. Given el adaptador y su contrato escrito, When un `tester` que no leyó el código escribe las pruebas, Then todas pasan o cada fallo es una divergencia real con el contrato.
- AC2. Given un hook que sale con código ≠ 0, When el adaptador lo corre, Then su stdout no decide (ni deniega ni encola) y el fallo queda en stderr.
- AC3. Given un stdin que no es JSON, When corre un evento, Then sale la respuesta neutra con exit 0 y el motivo en stderr.
- AC4. `make mutation` sobre `antigravity.py` con estas pruebas: sin texto, ≥ 95 %; cada sobreviviente triado (6 equivalentes).
- AC5. Given un `settings.json` inválido o la salida de un hook que es JSON pero no un objeto, When corre el adaptador, Then respuesta neutra y aviso en stderr (ausente: silencio).
