# Changelog

Cambios notables del kit. El formato sigue [Keep a Changelog](https://keepachangelog.com/).
La versión canónica está en `config/harness.yaml`.

## [Unreleased]

- Extiende el estándar de producción en Vercel: fallos de persistencia e integraciones críticas con `console.error` estructurado sanitizado (prohibido catch vacío y `console.warn` como único rastro); health profundo `/api/health` si hay base (conexión + esquema/migraciones; 200/503; `Cache-Control: no-store`; fail-closed; sin fugas). Compatibilidad con `/health` y `/api/system/health` si ya son el path de los consumidores. Landscape: control `deep_health`. Checklist de revisión / @Auditor en `.cursor/skills/_shared/vercel-production.md`. Plantillas de smoke y `HEALTH_PATH` apuntan a `/api/health`.
- Estándar de producción en Vercel: smoke post-deploy (health/system y esquema si hay base; falla 500/503/desajuste), regla de cambio de esquema (migración idempotente, test de consistencia, aplicación en prod documentada; el tag no migra solo) y logs de persistencia sanitizados sin catch vacío. Guía: `.cursor/skills/_shared/vercel-production.md`. Landscape: sección Operación en Vercel. Plantillas `deploy-production.yml` y `scripts/post-deploy-smoke.sh` (init/update solo si faltan). El smoke usa el alias de producción (`vars.PRODUCTION_BASE_URL` o línea `Aliased:`), no la URL única con hash (SSO/302). Si el repo tiene `deploy-production.yml`, solo Actions publica al pushear el tag.
- Gate Gitleaks en Build (paralelo con SAST): historial/diff y árbol, `.gitleaks.toml`, `--redact=100`. Cualquier hallazgo falla. El Build Report registra PASS/FAIL, comando y versión.
- Deploy no pushea ni publica si el gate Gitleaks del Build Report no está en PASS.
- Landscape: sección Seguridad de plataforma (`secret_scanning`, `push_protection`, `readonly_db_role`) para Onboard y Design.
- CI del kit: workflow `secret-scan.yml` con gitleaks 8.30.1 (sha256 verificado).
- Deploy en dos fases: `vercel deploy` sin `--prod` (dev) y, para prod, tag semver (`vX.Y.Z`, bump patch por defecto) antes de `vercel --prod`.
- Tras el deploy de dev, alias al host de producción con `-dev` al final de la primera etiqueta (`acme.vercel.app` → `acme-dev.vercel.app`).
- Prod (tag semver y `vercel --prod`) pide autorización después de la URL de dev. El pedido inicial de deploy no alcanza.
- Antes de git y de Vercel, Deploy pregunta si es dev y prod o solo prod. Dev se salta cuando el proyecto solo tiene producción.
- UI: el producto elige design system (landscape / `harness.project.yaml` / código / pregunta). `@infosails/design-system` es una opción, no un lock-in.
- Se elimina Linear (tracker, import, MCP, `memory/trackers/`, flags de `infosails-init`).
- README: guía de uso del ecosistema (quick start, frases, primera historia, troubleshooting) antes de la referencia del kit.
- Textos del kit en español neutro (tú; sin voseo rioplatense).

## [0.14.0] - 2026-09-14

Snapshot actual del kit al abrir el repositorio:

- Orquesta + Leads: Discovery, Bug, Design, Build, Onboard, Deploy
- Grafo de subagentes (frontier en paralelo), crítico de calidad y lecciones (`LSN-…`)
- Deploy: `git push` a `main` y `vercel --prod`; informes en `memory/deploys/`
- Costos de tokens por historia (`memory/costs/`, hook Cursor)
- Pack runtime (`./scripts/pack`) sin playground
- Licencia Apache 2.0 y archivos de comunidad (issues, seguridad, contribución)

Historial git anterior: ver commits en `main`.
