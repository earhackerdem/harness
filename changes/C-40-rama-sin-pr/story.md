## C-40: el cierre avisa de trabajo que se queda en local o sin PR

**Origin:** GlobalHealth, 2026-12-31: `feat/perfil-sexo-obligatorio-cancer` acumuló 16 commits que solo existían en una
Mac hasta que Saúl Pérez preguntó. «PR always» estaba escrita; ningún hook la miraba.
**Triage:** un cambio de harness (un hook y docs), 2026-12-31. Saúl Pérez: «procede según tu propuesta».

### Story
Como Saúl Pérez (autor), quiero que al cerrar se me avise de una rama con trabajo sin subir o sin PR, para que nada se
quede solo en una máquina.

### Acceptance criteria
**AC1: commits sin subir**
Given una rama `feat/x` con commits que no están en ningún remoto, When el agente cierra, Then se frena una vez y el
mensaje nombra la rama, cuántos commits y pide subir y abrir PR (en borrador si no está terminado).

**AC2: subida sin PR**
Given la rama subida y `gh` sin ningún PR abierto para ella, When cierra, Then se frena una vez.

**AC3: lo que está en orden pasa**
Given un PR abierto al día, o un PR cerrado o mergeado cuyo head es el commit actual, When cierra, Then no se frena.

**AC4: donde no aplica**
Given una rama protegida, un repo sin remoto o una rama sin commits propios, When cierra, Then no se frena.

**AC5: sin `gh` o con `gh` fallando**
Then los commits sin subir se avisan igual; una rama ya subida no se frena.

### Notes
- Solo mira la rama actual: una rama que se dejó atrás al cambiar a otra no se revisa.
