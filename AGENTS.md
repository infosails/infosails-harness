# AGENTS.md — InfoSails Harness (kit)

## Jerarquía

Usuario ↔ Orquesta ↔ Lead ↔ agentes internos (**grafo**; frontier en paralelo).

Guía: `.cursor/skills/_shared/lead-subagents.md` (grafo + frontier)

## Modo playground

Si existe `playground/harness.project.yaml` → `PROJECT_ROOT = playground/`.

## Skills

| Skill | Rol |
|-------|-----|
| director | Orquesta (costos: `costs.md`) |
| discovery | Discovery Lead |
| bug | Bug Lead |
| design | Design Lead (hexagonal + Mermaid + ui-designer / kit UI del producto) |
| build | Build Lead (TDD, cov≥85%, CCN≤10, mutación, SAST, Gitleaks, Playwright+Gherkin) |
| onboard | Onboard Lead (hidratar memoria desde proyecto ya iniciado) |
| deploy | Deploy Lead (git `main`, vercel dev, tag semver, `vercel --prod`; home versiona `memory/`) |

Grafo de ejecución y crítico: `_shared/graph.md`, `critic.md`, `lessons.md`.  
Producción en Vercel: `_shared/vercel-production.md`.
