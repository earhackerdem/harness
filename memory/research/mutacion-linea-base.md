# Mutation testing: línea base del adaptador de Antigravity (medido 2026-11-07)

Pregunta de Saúl Pérez (arquitecto): ¿cómo asegurar que el tester no es confirmista? La separación tester/implementador evita
copiar el código, pero no obliga a pensar más allá de los criterios. Antes de cambiar el tester se midió si el problema existe.

## [MEDIDO] Qué se midió
- **Código mutado:** `.claude/hooks/antigravity.py` (263 líneas, C-29), 308 mutantes por AST (`scripts/mutation.py`).
- **Pruebas:** `changes/C-29-antigravity-paridad/check.sh` (26 casos de caja negra). **Sesgo declarado:** las escribió el mismo
  agente que escribió el código, no un tester independiente: mide la fuerza de las pruebas, no la del método tester→impl.
- **Resultado crudo:** 210 muertos · 98 sobreviven · **68,2 %**.
- **Sin mutantes de texto** (los textos de log y las claves del payload son el ruido): 153 mutantes, 116 muertos, 37
  sobreviven, **75,8 %**. Los 61 supervivientes de texto no se triaron uno a uno.

| Tipo | Mutantes | Sobreviven |
|---|---|---|
| if | 31 | 4 |
| ret | 31 | 8 |
| cmp | 25 | 6 |
| bool (and/or) | 35 | 8 |
| not | 8 | 1 |
| int | 13 | 4 |
| bconst | 5 | 2 |
| jump | 5 | 4 |
| str | 155 | 61 |

## [TRIAJE, juicio del autor, sin verificar uno por uno] Los 37 que no son de texto
**Equivalentes o ruido (~14):** `ensure_ascii` (L258), el tope de 55 s (L123), el `if p.stderr.strip()` que solo decide si se
escribe a stderr (L127), `return {}` del final (L240) y la rama por omisión del error de `PreToolUse` (L255), el filtro de
`matcher` por evento (L104, ×3: hoy ningún evento sin herramienta lleva `matcher` en `settings.json`).

**Huecos reales (~23), en cinco grupos, y son justo los caminos que importan:**
1. **`Stop`** (L142, L230, L233, L236, L237, L215): el camino «un hook pide seguir (`decision: block`) → el agente recibe el
   motivo» **no tiene ninguna prueba que lo afirme** (cambiar `== "block"` por `!=` no rompe nada); tampoco que un subagente o
   un padre a medias no reciban el recordatorio de la bitácora, ni `stop_hook_active`.
2. **`UserPromptSubmit` en el turno 0** (L199 ×4): las sugerencias de skill por turno no tienen prueba (solo se vieron
   funcionar en vivo, a mano).
3. **Hooks de un subagente** (L192 ×3, L193): que reciba solo el perfil y la versión, no la bandeja de entrada.
4. **Un marcador de rol falsificado en el fondo de la transcripción** (L65 ×3, L66): solo se prueba el marcador al principio;
   «más allá de la línea 8 se ignora» no, y esa es la defensa.
5. **El motivo de un `deny`** (L140): se afirma que se bloquea, no qué texto recibe el modelo. Y la rama de `notebook_edit` (L84)
   no se ejercita.

**Causa común [MEDIDO]:** el adaptador **falla abierto** (cualquier excepción → `allow`, por diseño: Antigravity falla cerrado).
Eso hace que un mutante que revienta dé el mismo resultado observable que el código correcto: `return None` en vez de `[]` (L97,
L133, L169, L219), el índice `[3]` en vez de `[2]` (L236) o `return name, a` roto (L88) sobreviven porque la excepción se
traga. Las pruebas afirman «dejó pasar» y no «sin error». Una sola aserción barata, **«stderr vacío en los caminos buenos»**,
mataría la mayoría.

## Lo que esto sostiene y lo que no
- **Sostiene** [MEDIDO]: unas pruebas con 26 casos verdes dejan sin afirmar los caminos más delicados del componente. La
  cobertura de línea no lo habría dicho: esos caminos se ejecutan.
- **No sostiene:** que el método tester→impl sea confirmista (aquí no hubo tester independiente), ni un umbral universal. El
  75,8 % es una línea base de un archivo.
- **Fuentes del argumento:** MuTAP (mutantes en el prompt: hasta +28 % de fallos detectados, arXiv 2308.16557), ACH de Meta (el
  49 % de las pruebas útiles no suman cobertura, arXiv 2501.12862): `memory/research/edge-cases.md`.
- **Costo medido:** 308 mutantes con 6 procesos y una prueba de ~4 s: unos 5 minutos. En Odoo (ORM, base de datos) sería mucho
  más lento: por eso la compuerta va acotada al diff (`SINCE=`) y solo a lógica.

## Qué cambió en el harness (C-32, 0.5.11)
`scripts/mutation.py` + `make mutation` (sin dependencias, Python 3.9+); el `tester` hace un **inventario de escenarios** antes
de escribir pruebas (partición, límites, tablas de decisión, estados, las seis categorías y la clase «solo un agente»:
doble envío, dos sesiones, orden inverso, reloj movido) y afirma «sin error tragado»; `epe-3-execute` gana la **compuerta de
mutación** (paso 5 del ciclo por tarea) para cambios con lógica. Pendiente: medirlo en Antigravity; cerrar los huecos de C-29.

## Segunda medición: tester independiente (2026-11-08)

Cambio de juguete con contrato escrito (`evaluate(results, min_score, equivalent)`: fronteras, tabla de decisión, entradas inválidas;
copias en `mutacion-tester-independiente/`). Un subagente `tester` escribió las pruebas solo desde 7 criterios y el contrato
(sin implementación), salió en rojo (ImportError); un `implementer` distinto las puso en verde sin tocarlas.
**[MEDIDO]** 60 pruebas verdes, 0 fallos. `make mutation`: 59 mutantes, 56 muertos, **94,9 %**. Muertos el 100 % de cmp, bool, not, int,
if, ret y bconst; los 3 sobrevivientes son textos de mensajes de `ValueError`, que el contrato no fija (equivalentes por contrato).
Contra la línea base de pruebas del mismo autor (75,8 % sin textos), un tester independiente con inventario llegó a 100 % sin textos.
**Límites:** una sola corrida; módulo puro de 53 líneas con contrato cerrado (el caso fácil para el método); el tester dijo 63 pruebas
y eran 60 (su cuenta, no un fallo del método). No prueba que el inventario sea la causa: falta una corrida de control sin inventario.

## Tercera medición: el adaptador con tester independiente (C-33, 2026-11-08)

Mismo archivo que la línea base (`antigravity.py`), pruebas nuevas: 126 casos de caja negra de un `tester` que solo vio un contrato y
esta nota (declaró los archivos leídos: ningún código). **[MEDIDO]** Primero encontró 5 fallos: 2 reales (exit ≠ 0 con `deny` en stdout
denegaba) y 3 silencios (sin aviso en stderr); corregidos, 126 verdes. Mutación: 314 mutantes, **86,0 % bruto, 91,7 % sin texto**
(144/157), contra 68,2 % y 75,8 % de las pruebas del mismo autor. Sobrevivientes no textuales (13): 6 equivalentes
(tope de timeout 55→56, 30→31, `ensure_ascii`, `return 0`, línea repetida de allow, `{}` con otra pila), 4 huecos del contrato
(`notebook_edit`, `session_id` «nosession», regex inválida), 3 por falla abierta.
**Lo que enseña:** (1) la calidad la acota el contrato: lo que el contrato no dice, el tester no lo prueba; los sobrevivientes
se leen como huecos del contrato. (2) La falla abierta sigue siendo la causa común de los débiles. **Sesgo:** contrato escrito por el
mismo agente que midió la línea base; una corrida; falta el control sin inventario.

### C-33, segunda vuelta: huecos del contrato cerrados (2026-11-08)

Se amplió el contrato (`notebook_edit` y orden de argumentos de ruta, `session_id`/`transcript_path`/`source` a los hooks, matcher con regex
inválida, raíz sin `workspacePaths`, `settings.json` inválido, salida de hook que no es objeto) y el mismo `tester` independiente
añadió 47 pruebas (173): 7 fallaron y eran 2 silencios reales (`settings.json` roto y JSON que no es objeto; corregidos).
**[MEDIDO]** 322 mutantes, 92,9 % bruto, **96,3 % sin texto (157/163)**. Los 6 no textuales que quedan son equivalentes: `return 0`→None
(`sys.exit(None)` es 0), `ensure_ascii` (igual al parsear), tope de timeout 55→56, `Eq→NotEq` en una rama que la línea siguiente repara,
y dos `return`→None que fallan abierto con la misma salida. De los textos, 8 mutantes de `EVENT_TO_CLAUDE` revelaron **código muerto**
(solo se definía): eliminado. Serie: 75,8 % → 91,7 % → 96,3 % sin texto.
