# AGENTS.md — Proyecto InfoSails

**Orquesta → Lead de proceso → agentes internos (grafo / frontier ∥)**

Cada Lead ejecuta el **grafo** de su proceso (frontier → subagentes ∥).  
Guía: `.cursor/skills/_shared/lead-subagents.md` y `graph.md`.

## Memoria

| Ruta | Rol |
|------|-----|
| `memory/director-state.json` | Orquesta |
| `memory/blueprints/` | Historias |
| `memory/bugs/` | Bugs |
| `memory/architecture/` | Landscape + ADRs |
| `memory/designs/` | Design Packages |
| `memory/builds/` | Build Reports |
| `memory/onboard/` | Informes de seed (Onboard) |
| `memory/deploys/` | Deploy Reports (SHA en `main`, tag semver, URLs dev y prod) |
| `memory/lessons/` | Calidad rechazada aguas arriba (LSN-…) |
| `memory/costs/` | Tokens por historia (hook Cursor) |
| `memory/processes/` | Estado/inbox/outbox por Lead |

## Pipeline

Discovery → Design → Build → Deploy.  
Bugs: Bug → Build → Deploy.  
Brownfield: Onboard → (memoria as-is) → Discovery solo para lo nuevo.

Build: TDD, cobertura ≥85%, CCN≤10, mutación, SAST, Gitleaks, WPs en paralelo, Playwright + Gherkin.  
Deploy: exige Gitleaks PASS en el Build Report; si no, no hay push ni deploy. Después pregunta si es dev y prod o solo prod, commit y push a `main`. Vercel dev solo si eligieron ambos. El tag semver y la publicación de prod esperan otra autorización. Si hay `deploy-production.yml`, solo Actions publica al pushear el tag. Tras prod: smoke contra el alias (health/system y esquema si hay base); 500, 503 o desajuste = no Live.

Proyectos en Vercel: smoke post-deploy, cambios de esquema con migración idempotente + test de consistencia + aplicación en prod documentada (el tag no migra solo), fallos de persistencia e integraciones críticas con `console.error` sanitizado (nunca catch vacío ni solo `console.warn`), y health profundo `/api/health` si hay base (conexión + esquema; 200/503; `no-store`). Guía: `.cursor/skills/_shared/vercel-production.md`.
