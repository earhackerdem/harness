# Exploration — C-01-product-layer

Date: 2026-10-08 · Base branch: `main` · Explored by: Saúl Pérez (author) with Claude

## 1. Input validation
| Check | Result |
|---|---|
| As/I want/so that story with a concrete role | ✅ |
| Each AC in Given/When/Then with concrete data | ✅ |
| No imposed technical solution | ✅ (artefact names are the product, not an implementation) |

## 2. Coverage matrix per criterion
| AC | Coverage | Where | Missing |
|---|---|---|---|
| AC1 | ❌ New | nothing above `changes/` today (`AGENTS.md` map) | skill + template |
| AC2 | 🟡 Partial | `make epe-new SLUG= STORY=` already copies an existing story (`scripts/epe-new.sh`) | PRD skill/template, `Origin:` line in story templates |
| AC3 | 🟡 Partial | per-change NFRs exist in `templates/*/exploration.md` §4 and `plan.md` "Constraints addressed" | product-level budget, team-first question, ADR landing |
| AC4 | 🟡 Partial | `AGENTS.md` exists; no procedure fills it from an existing repo | skill with verify-not-generate rule and markers |
| AC5 | ❌ New | `epe-1-explore` reads `memory/` only | read `product/`; calibration ladder in `AGENTS.md` |

## 3. What looked useful and was discarded
- Copying BMAD's `document-project`: BMAD itself retired it (*"the evidence advises against"*). Verify, don't generate.
- A mandatory PRD gate: contradicts the four tools and the harness's own "calibrate, don't ritualize".
- A `product/architecture.md` with diagrams: too heavy for the layer's purpose; the technical brief fixes decisions, the
  per-change `plan.md` keeps the design.

## 4. Non-functional constraints
| # | AC | Finding | Light | Alternative |
|---|---|---|---|---|
| 1 | all | the layer must stay optional and cheap; hooks must not gate `product/` | 🟡 | `product/` added to `exempt` |
| 2 | AC4 | writing into `AGENTS.md` is outward for the agent's own rules | 🟡 | skill proposes the block, the human pastes/approves; markers keep it auditable |

## 5. Classification
**Extension.** Hooks for the plan: `epe-new.sh` already takes `STORY=`; `_config.DEFAULTS["exempt"]` gets `product/`.

## 6. Blocking questions
None: Saúl approved the proposal ("procede") with the four artefacts and the team-first question as blocking step.

## 7. Sources
`memory/research.md#prd`, `#tech-nfr` (Spec Kit templates, BMAD docs, Kiro docs, OpenSpec docs via the course harness's research).
