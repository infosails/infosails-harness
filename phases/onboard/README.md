# Proceso Onboard

**Lead:** Onboard Lead  
**Skill:** `.cursor/skills/onboard/SKILL.md`  
**Output:** `memory/architecture/` + `memory/blueprints/` (Done) + `memory/onboard/`  
**Estado interno:** `memory/processes/onboard/state.json`

Hidrata la memoria de un proyecto **ya iniciado** (brownfield) sin pasar por Discovery historia a historia. No escribe código de producto. Completa **Seguridad de plataforma** (`secret_scanning`, `push_protection`, `readonly_db_role`) y **Operación en Vercel** (`post_deploy_smoke`, `schema_change_rule`, `persistence_logging`, `deep_health`) en el landscape.
