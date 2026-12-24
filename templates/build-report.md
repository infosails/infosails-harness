# [BR-ID] Build Report: [Nombre corto]

> **Design Package:** [DS-ID]
> **Blueprint / Bug:** [BP-ID | BUG-ID]
> **Status:** Ready for Deploy | Blocked
> **Creado por:** Build Lead
> **Estándares:** TDD · cobertura ≥85% · mutación · SAST · Gitleaks · Playwright + Gherkin · esquema · persistencia sin silencio · health profundo

## 1. Resumen
* 

## 1b. Prerrequisitos (claves / secretos / acceso / capacidad de probar)
| Ítem | ¿Presente? | Cómo se resolvió |
|------|------------|------------------|
| | sí / pedido / n/a | env / usuario / mock autorizado |
| Playwright + browsers | | |
| BASE_URL / app alcanzable | | |
| Datos / usuarios Gherkin | | |

* Pedidos al usuario en esta corrida:
* 

## 2. Work packages
| ID | Descripción | depends_on | writes | Estado |
|----|-------------|------------|--------|--------|
| WP-01 | | | | done |

## 3. TDD (memoria = test en el diff, no el % de cobertura)
| WP | test_files (mismo diff) | red_first | business_asserts (Gherkin/Core) | Crítico WP |
|----|-------------------------|-----------|----------------------------------|------------|
| WP-01 | | sí/no | | pass / fail |

* Mutación (más abajo) debe matar mutantes de esos asserts. Coverage solo no cierra esta sección.

## 4. Cobertura
| Scope | Métrica | Resultado | Gate (≥85%) |
|-------|---------|-----------|-------------|
| Historia / diff | lines (o statements) | % | PASS / FAIL |
| | branches (si aplica) | % | PASS / FAIL / n/a |

Comando(s):

```bash
```

## 4b. Complejidad ciclomática
| Scope | max CCN | Umbral | Gate |
|-------|---------|--------|------|
| Funciones nuevas/tocadas | | ≤10 | PASS / FAIL |

Herramienta + comando:

```bash
```

Ofensores (path, símbolo, CCN):

| Path | Símbolo | CCN |
|------|---------|-----|
| | | |

## 5. Mutación
| Scope | Score | Umbral | Gate |
|-------|-------|--------|------|
| | % | ≥70% (default) | PASS / FAIL |

Herramienta + comando:

```bash
```

## 5b. SAST (análisis estático de seguridad)
* Herramienta: Semgrep | Bandit | otro:
* Scope (paths):
* Ejecutado: sí / blocked
* Gate (ERROR/HIGH/CRITICAL in-scope): PASS / FAIL
* Comando:

```bash
# ej. semgrep --config auto --error <paths>
```

| Hallazgo | Severidad | Path | In-scope | Acción |
|----------|-----------|------|----------|--------|
| | | | sí / preexistente | fix / aceptar / n/a |

## 5c. Gitleaks (gate de secretos)
* Herramienta: gitleaks
* Versión:
* Ejecutado: sí / no
* Gate: PASS / FAIL
* `--redact=100`: sí
* Comandos:

```bash
# historial / diff
# gitleaks git . --config .gitleaks.toml --redact=100 --no-banner --log-opts="--all"
# árbol
# gitleaks dir . --config .gitleaks.toml --redact=100 --no-banner
```

| Hallazgo (regla) | Path | Commit | Acción |
|------------------|------|--------|--------|
| | | | fix / n/a |

* El valor del secreto **no** se incluye. “Sin secretos” solo no cierra este gate: hace falta PASS/FAIL, comando y versión.

## 5d. Esquema de base de datos
* ¿El diff toca modelos/esquema (`schema.ts`, `sql/*.sql`, Drizzle/Prisma/otro)?: sí / no
* Migración idempotente (path):
* Test de consistencia esquema/código vs SQL (PASS / FAIL / n/a):
* Cómo se aplica en producción (el tag no migra solo):
* Gate: PASS / FAIL / n/a

## 5e. Persistencia e integraciones críticas (observabilidad sin silencio)
* ¿Hay escrituras a store o integraciones críticas?: sí / no
* ¿Catch vacío, swallow o solo `console.warn`?: no (obligatorio)
* `console.error` estructurado sanitizado (`event`/`operation`, código, `requestId` si hay; sin PII, SQL, tokens, payloads ni URLs): sí / n/a
* Gate: PASS / FAIL / n/a

## 5f. Health profundo (si hay base)
* Path (`/api/health` o compatible `/health` / `/api/system/health`):
* Conexión (lectura liviana) + esquema/migraciones: sí / n/a
* 200 sano / 503 degradado; `Cache-Control: no-store`; fail-closed: sí / n/a
* Respuesta sin secretos, SQL, stacks ni PII: sí / n/a
* Gate: PASS / FAIL / n/a

## 6. E2E (Playwright + Gherkin)
* Herramienta: **Playwright**
* Ejecutado: sí / skipped
* Razón si skipped:
* Resultado suite:
* Comando:

```bash
# ej. pnpm test:e2e / npx playwright test
```

### Mapeo Gherkin → Playwright
| Escenario (BP) | Spec / test | Resultado |
|----------------|-------------|-----------|
| Escenario 1: … | e2e/….spec.ts | PASS / FAIL |
| Escenario 2: … | | |
| Escenario 3: … | | |

## 7. Gates
* [ ] Prerrequisitos (claves/accesos)
* [ ] Capacidad de probar (Playwright + URL/datos)
* [ ] TDD (incl. seguridad de comportamiento si aplica)
* [ ] Cobertura ≥ 85%
* [ ] Complejidad ciclomática (CCN ≤ 10 nuevas/tocadas)
* [ ] Mutación
* [ ] SAST (sin bloqueantes in-scope)
* [ ] Gitleaks (PASS; comando y versión en § 5c)
* [ ] E2E Playwright + Gherkin (o skip justificado)
* [ ] Guardrails DS
* [ ] Todos los escenarios Gherkin PASS (o N/A)
* [ ] Esquema: migración idempotente + test de consistencia + aplicación en prod (o n/a)
* [ ] Persistencia e integraciones críticas sin silencio (`console.error` sanitizado) (o n/a)
* [ ] Health profundo si hay base (`/api/health` o path compatible; 200/503; `no-store`) (o n/a)

## 8. Cambios principales
| Path | Cambio |
|------|--------|
| | |

## 9. Infra tocada (Vercel / GCP)
* 

## 10. Cómo reproducir verificación

```bash
# tests
# coverage
# mutation
# complexity (lizard --CCN 10 …)
# sast
# gitleaks (historial + árbol, --redact=100)
# e2e
```
