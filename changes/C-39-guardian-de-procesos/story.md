## C-39: no matar procesos a ciegas, y el guardián de la base sin falsos positivos

**Origin:** GlobalHealth. 2026-12-30: un `pkill -f` por patrón cerró los editores y navegadores de Saúl Pérez.
2026-12-31: revisión adversarial de las correcciones de C-37 (8 de 16 comandos inocentes bloqueados, 2 huecos).
**Triage:** un cambio de harness (hooks y docs), 2026-12-31.

### Story
Como Saúl Pérez (autor), quiero que el agente no pueda matar procesos que no identificó, y que el guardián de la base
no bloquee comandos que solo mencionan algo peligroso, para que las puertas protejan sin estorbar.

### Acceptance criteria
**AC1: matar a ciegas se bloquea, en los dos perfiles**
Given cualquier perfil, When el agente corre `pkill -f vite`, `killall node`, `kill $(lsof -t -i:5173)`,
`pgrep x | xargs kill`, `kill -9 -1` o `kill 0`, Then se bloquea y el mensaje dice listar, revisar y matar por PID.

**AC2: matar lo identificado pasa**
Given el mismo hook, When corre `kill 4321`, `kill %1`, `kill $!`, `kill -0 4321` o `pgrep -fl vite`, Then pasa.

**AC3: mencionar no es ejecutar**
Given `database.stage: persistent`, When corre `rg -n 'drop table|psql' docs` o un commit cuyo mensaje dice
`CLAUDECODE=`, Then pasa; y `echo 'DROP TABLE u' | psql` sigue bloqueado.

**AC4: los dos huecos**
Given `persistent`, When corre `export -n CLAUDECODE && git commit -m x` o `env - git commit -m x`, Then se bloquea.

**AC5: los límites están escritos**
`docs/database-stage.md` dice que `DELETE FROM`, `DROP COLUMN`, `drop_all()` y `docker rm -v` no se bloquean.

### Notes
- Fuera: ver un script que mate o borre por dentro; comprobar que un PID literal sea el correcto; ampliar qué comandos
  de base se consideran destructivos; eximir merges en `database_problem` (sin reproducir).
