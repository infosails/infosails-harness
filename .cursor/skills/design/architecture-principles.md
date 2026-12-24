# Principios de arquitectura (org) — Design Lead

Directivas fijas. Solo se excepcionan con **ADR Accepted**.

## 1. Modularidad antes que microservicios

- Default: **modular monolith** (o pocos deployables) con **límites claros**.
- **Microservicios solo si es absolutamente necesario.**
- Para proponer un microservicio nuevo hay que justificar al menos uno de:
  - Escalado / ciclo de vida / fallo aislado que un módulo no resuelve
  - Ownership / compliance / equipo que exige frontera de deploy
  - Tecnología o SLA incompatible en el mismo proceso
- “Por si acaso”, “más moderno” o “separar front/back” **no** bastan.
- Si dudas → **no** splits a microservicio; profundiza capas hexagonales.

## 2. Arquitectura hexagonal (puertos y adaptadores)

Todo artefacto/deployable (aunque sea monolito) debe diseñar capas lógicas explícitas:

| Capa | Contiene | No contiene |
|------|----------|-------------|
| **Domain** | Entidades, reglas, invariantes | I/O, frameworks, HTTP, DB |
| **Application** | Casos de uso / orquestación | Detalles de infra |
| **Ports** | Interfaces (entrada/salida) | Implementaciones |
| **Adapters inbound** | HTTP, CLI, jobs, UI controllers | Reglas de negocio |
| **Adapters outbound** | DB, colas, APIs externas, storage | Reglas de negocio |

Dependencias: **adapters → application/domain** (hacia adentro), nunca al revés.

En el Design Package y en paths de Build: nombrar carpetas/módulos alineados a estas capas.

## 3. Repos y deployables

- Preferir monorepo / pocos repos con módulos hexagonales.
- Multi-repo o multi-servicio ≠ obligatorio; solo si la justificación de §1 aplica.
- Build implementa las capas del DS; no inventa otro estilo.

## 4. Checklist anti-microservicio

Antes de `propose` un servicio nuevo:

- [ ] ¿Se puede resolver con módulo + puerto/adaptador en el deployable actual?
- [ ] ¿El dolor es de frontera real (escala/fallo/ownership) o solo de organización de código?
- [ ] ¿Hay ADR Accepted que lo autorice?

Si no → diseño hexagonal dentro del artefacto existente.

## 5. UI — design system del producto

- **No hay kit UI obligatorio.** El producto elige (shadcn, MUI, InfoSails, custom, ninguno, …).
- Resolver: landscape → `harness.project.yaml` → código existente → **preguntar**. Documentar la elección.
- El agente `ui-designer` lee la **spec del kit elegido**, **perfiles y tipo de app del BP**, y **pregunta sabores/características** (tema, acento, densidad, features, variantes) antes de diseñar.
- Cambiar de kit a mitad de producto → **ADR Accepted** (no mezclar dos sistemas en la misma UI).
- Ver `.cursor/skills/design/ui-designer.md` y `config/harness.yaml` → `org.design_system`.

## 6. Diagramas Mermaid

- El agente `architect` documenta **componentes** y **secuencias** en Mermaid.
- Obligatorios en landscape (sistema), ADRs con impacto estructural/flujo, y Design Packages.
- Ver `.cursor/skills/design/diagrams.md`.

## 7. Operación en Vercel

Todo proyecto publicado en Vercel cumple [../_shared/vercel-production.md](../_shared/vercel-production.md):

- Smoke post-deploy de health/system y, si hay base, alineación de esquema. Falla con 500, 503 o desajuste.
- Cambio de esquema: migración idempotente, test de consistencia y aplicación en prod documentada. El deploy por tag no migra solo.
- Persistencia e integraciones críticas: nunca silenciar el fallo (`catch` vacío o solo `console.warn`); `console.error` estructurado sanitizado (sin PII, SQL, tokens ni credenciales).
- Si hay base: health profundo `/api/health` (o path compatible) con conexión y esquema; 200/503; `Cache-Control: no-store`; fail-closed; sin fugas.

Onboard y Design registran `post_deploy_smoke`, `schema_change_rule`, `persistence_logging` y `deep_health` en el landscape.
