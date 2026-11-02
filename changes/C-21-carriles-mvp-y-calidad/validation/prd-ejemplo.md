# PRD — Tienda de barrio

Date: 2026-11-02 · Author: Ana López (dueña) · Status: draft · Brief: product/brief.md

## 1. Context and goals
La tienda lleva el stock en una libreta y cierra la caja sumando tickets a mano. Quiere vender, ver el stock y cerrar la caja
desde el mostrador. O1: cerrar la caja en menos de 5 minutos. O2: ninguna venta sin stock.

## 2. Functional requirements
| ID | As a … | The system shall … (observable) | Priority (M/S/C/W) | Outcome |
|---|---|---|---|---|
| FR-001 | cajero | register a sale and lower the stock | M | O2 |
| FR-002 | encargada | show today's total | M | O1 |

## 3. Non-functional requirements (measurable; unknown → NEEDS CLARIFICATION)
| ID | Attribute | Stimulus → response → measure | Priority | Source |
|---|---|---|---|---|
| NFR-001 | usability | a new cajero → registers a first sale → without help in under 2 minutes | M | brief |
| NFR-002 | accessibility | every screen → keyboard only and a screen reader → WCAG 2.2 AA | M | brief |
| NFR-003 | reliability | the shop's internet drops → sales keep registering → none lost after 24 h offline | S | brief |

## 4. Epics
### E1 — Vender sin errores
Covers: FR-001, NFR-001 · Stories:
- US-01 As a cajero, I want to register a sale, so that the stock updates on its own.
  - AC1 — Venta simple: Given the product «Café 250 g» with stock 10, When the cajero sells 2, Then the stock shows 8.
  - AC2 — Sin stock: Given «Café 250 g» with stock 0, When the cajero sells 1, Then the screen says «Sin stock» and nothing is sold.
- US-03 Como cliente, quiero consultar el precio, para no tener que preguntar.
  - AC1 — Precio: Dado el producto «Café 250 g» a 4,50, Cuando el cliente escanea su código, Entonces ve «4,50 €».

### E2 — Cerrar la caja
Covers: FR-002, NFR-002 · Stories:
- US-02 As an encargada, I want to see today's sales, so that I close the till in minutes.
  - AC1 — Cierre: Given 3 sales of 10, 20 and 5, When the encargada opens «Cierre», Then the total shows 35.

## 5. Traceability
| Outcome | Epic | FR | NFR |
|---|---|---|---|
| O2 | E1 | FR-001 | NFR-001 |
| O1 | E2 | FR-002 | NFR-002 |

## 6. Out of scope and open questions
- Out: invoices, suppliers.
