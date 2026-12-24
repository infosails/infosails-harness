# Estándares de Build (InfoSails)

Obligatorios para el **Build Lead** y sus agentes. No negociables sin ADR Accepted.

## TDD

Orden por unidad de trabajo:

1. **Red** — escribir prueba que falla (comportamiento del Design Package / Gherkin).
   Incluir **pruebas de seguridad de comportamiento** cuando el Core lo exija (authz, validación, no filtrar secretos/PII).
2. **Green** — mínima implementación que pase.
3. **Refactor** — limpiar sin bajar cobertura ni romper pruebas.

Prohibido: implementar producción sin prueba roja previa en esa unidad.

La memoria de TDD **no** es este skill. Es el test en el diff del WP (mismo cambio que el código) y los mutantes de negocio que mata. Coverage ≥85% no alcanza.

Antes de marcar `tdd-dev:<WP>` `done`, el Lead corre el crítico de WP ([../_shared/critic.md](../_shared/critic.md)): `git diff` de `writes[]`, `test_files` no vacío, `business_asserts` del Gherkin/Core.

SAST (análisis estático) **no** sustituye el Red de seguridad: el estático lo corre el agente `sast` tras cobertura; ver [sast.md](sast.md). El gate de secretos lo corre `gitleaks` en paralelo; ver [gitleaks.md](gitleaks.md).

## Cobertura

| Métrica | Mínimo |
|---------|--------|
| Line / statement coverage (código tocado por la historia) | **≥ 85%** |
| Preferible también branch coverage en código nuevo | ≥ 85% si la herramienta lo reporta |

Si la suite del repo mide global: el diff/nuevo código de la historia debe cumplir ≥ 85%.  
Gate rojo → no `complete`.

## Complejidad ciclomática

Tras **coverage-gate**, en **paralelo** con sast, gitleaks, mutación y e2e:

```text
coverage-gate → [ sast ∥ gitleaks ∥ mutation ∥ e2e ∥ complexity-gate ]
```

- Agente: `complexity-gate` — guía [complexity.md](complexity.md).
- Default: **CCN McCabe ≤ 10** por función **nueva o tocada** (scope de la historia).
- Funciones no tocadas no fallan el gate.
- Tocar una función que ya estaba > 10 exige bajarla a ≤ 10 (partir / refactor), no empeorarla.
- Default razonable de herramienta: **lizard** (u ESLint `complexity` / radon / gocyclo según stack).
- Gate rojo → no `complete`. Listar ofensores en el Build Report.
- Si no se puede correr → instalar o `blocked` — no fingir PASS.
- Ajuste de umbral solo con ADR Accepted.

## Mutación

- Ejecutar pruebas de **mutación** sobre el código de la historia (o paquete afectado).
- Umbral por defecto: **mutation score ≥ 70%** en el scope de la historia (ajustar solo con ADR).
- Si no hay runner de mutación en el stack: instalar/configurar uno razonable al stack (Stryker, mutmut, PITest, etc.) o `blocked` explicando el gap — no fingir mutación.
- Las pruebas de seguridad del TDD también deben contribuir a matar mutantes (no dejar authz sin assert efectivo).

## SAST — análisis estático de seguridad

Tras **coverage-gate**, en **paralelo** con Gitleaks, mutación, e2e y complejidad:

```text
coverage-gate → [ sast ∥ gitleaks ∥ mutation ∥ e2e ∥ complexity-gate ]
```

- Agente: `sast` — guía [sast.md](sast.md).
- Default razonable: **Semgrep** (u herramienta ya del repo).
- Gate rojo si hay hallazgos **ERROR/HIGH/CRITICAL** en el scope de la historia.
- No sustituye TDD ni mutación; cubre inyección, misconfig, deps vulnerables.
- Si no se puede correr la herramienta → pedir instalación o `blocked` — no fingir PASS.

## Gitleaks — gate de secretos

Tras **coverage-gate**, en **paralelo** con SAST, mutación, e2e y complejidad:

```text
coverage-gate → [ sast ∥ gitleaks ∥ mutation ∥ e2e ∥ complexity-gate ]
```

- Agente: `gitleaks` — guía [gitleaks.md](gitleaks.md).
- Correr sobre el **diff/historial** y el **árbol** del repo, con `.gitleaks.toml` y `--redact=100`.
- Cualquier hallazgo → gate rojo.
- El Build Report registra **PASS/FAIL**, comando y versión. “Sin secretos” solo no cierra el gate.
- Si no se puede correr → instalar o `blocked` — no fingir PASS.
- Nunca imprimir el valor de un hallazgo.

## Esquema de base de datos

Si el diff toca modelos o esquemas (`schema.ts`, `sql/*.sql`, Drizzle, Prisma u otro):

- Migración **idempotente** en el mismo cambio.
- Test **determinista** de consistencia entre esquema/código y las migraciones SQL.
- Documentar cómo se aplica en **producción** antes o durante el deploy. El deploy por tag **no** corre migraciones solo, salvo flujo explícito y aprobado.

Falta cualquiera → no `complete`. Detalle: [../_shared/vercel-production.md](../_shared/vercel-production.md).

## Observabilidad de persistencia e integraciones críticas

Prohibido `catch` vacío, swallow silencioso o `console.warn` como único rastro ante un fallo de persistencia o de integración crítica. Emitir `console.error` estructurado: `event`/`operation`, código de error sanitizado, `correlationId`/`requestId` si hay. Sin PII, sin SQL, sin tokens, sin payloads personales, sin credenciales ni URLs de conexión. Si la degradación es adecuada, la entrega al usuario puede seguir; el fallo igual queda en el log. Detalle: [../_shared/vercel-production.md](../_shared/vercel-production.md).

## Health profundo si hay base

Si el producto tiene base de datos: health profundo en `/api/health` (o `/health` / `/api/system/health` si ya es el path de los consumidores). Valida conexión (lectura liviana) y esquema/migraciones. 200 sano, 503 degradado, `Cache-Control: no-store`, fail-closed. Sin secretos, SQL, stacks ni PII en la respuesta. Detalle: [../_shared/vercel-production.md](../_shared/vercel-production.md) § 4.

## Paralelismo

- El `planner` parte en WPs con `depends_on[]` y `writes[]`. El frontier lanza los que no se pisan.
- Tests unitarios/integración en paralelo si el framework lo soporta.

## E2E — Playwright + Gherkin (obligatorio cuando hay UI/flujo)

### Herramienta
- E2E con **Playwright** (no Cypress u otro, salvo ADR Accepted de excepción).
- Si Playwright no está en el repo: **instalarlo y configurarlo** como parte del Build (deps, `playwright.config`, scripts npm/pnpm).
- Garantizar que se pueda ejecutar: `npx playwright install` (browsers) si falta.

### Fuente de verdad: escenarios Gherkin del blueprint
- Cada escenario **Dado que / Cuando / Entonces** del BP debe mapearse a una prueba Playwright (o step compartido).
- Nombrar tests/archivos de forma trazable (ej. `e2e/bp-…-escenario-1.spec.ts`).
- En el Build Report: tabla **Gherkin → Playwright** (PASS/FAIL por escenario).
- Fallo de un escenario Gherkin vía Playwright → gate rojo → no `complete`.

### Cuándo skip e2e
Solo si el cambio es **puro interno** sin borde usuario/HTTP observable (lib de domain sin adapter).  
Documentar `e2e_skipped` + razón. Si el BP tiene escenarios de UI/API y se skipea sin justificación → inválido.

### Garantizar que se pueda probar
Antes de correr e2e, el Build debe tener (o **pedir**):

| Necesidad | Ejemplo |
|-----------|---------|
| App alcanzable | `BASE_URL` / preview URL / `localhost` levantado |
| Playwright + browsers | instalados y script `test:e2e` |
| Datos / usuarios de prueba | credenciales de test (pedir si faltan) |
| Secretos de entorno de test | mismos criterios que § Prerrequisitos |

Si no se puede ejecutar: **pedir al usuario** lo faltante o `blocked` — no marcar e2e PASS inventado.

## Prerrequisitos (claves, secretos, acceso, **capacidad de probar**)

Antes de implementar o de correr gates que dependan de servicios reales **o de e2e**:

1. **Inventariar** lo necesario (del DS, landscape, `.env.example`, docs, código, **escenarios Gherkin**):
   - API keys, tokens, client secrets
   - Connection strings / credenciales DB
   - Project IDs (Vercel, GCP), service accounts
   - **BASE_URL** / entorno donde Playwright pegará
   - Usuarios/datos de prueba para los Gherkin
   - Playwright instalado + browsers
2. **Comprobar** si ya existen de forma segura (env, `.env` local no commiteado — **sin imprimir valores**).
3. Si falta algo **imprescindible** (incl. no poder correr Playwright):
   - **Pedirlo al usuario** con lista explícita.
   - Outbox `blocked` si bloquea el Build.
   - **No** inventar claves ni fingir e2e en verde.
4. Tras recibirlos: confirmar (sin eco del valor) y continuar.

Plantilla de pedido:

```text
Para poder construir y probar (Playwright + Gherkin) necesito:
1. BASE_URL — URL de la app (local o preview)
2. NOMBRE_VAR — para qué
3. Usuario/clave de prueba (si el escenario lo requiere)
4. Confirmación para instalar Playwright browsers si faltan
…
```

## Gates de salida (todos verdes)

- [ ] Prerrequisitos (claves/secretos/acceso) resueltos o skip justificado
- [ ] Capacidad de probar e2e garantizada (Playwright listo + URL/datos) o skip Gherkin justificado
- [ ] TDD seguido por work package (incl. tests de seguridad de comportamiento si aplica)
- [ ] Cobertura ≥ 85% (scope historia)
- [ ] Complejidad ciclomática: CCN ≤ 10 en funciones nuevas/tocadas
- [ ] Mutación ejecutada y score ≥ umbral
- [ ] SAST ejecutado sin hallazgos bloqueantes in-scope (o excepción documentada)
- [ ] Gitleaks ejecutado (historial/diff + árbol, `--redact=100`) con PASS, comando y versión en el Build Report
- [ ] E2E Playwright ejecutado mapeando Gherkin, o skip justificado
- [ ] Cada escenario Gherkin del BP: PASS en Playwright (o N/A justificado)
- [ ] Guardrails del Design Package respetados
- [ ] Si el diff toca esquema: migración idempotente + test de consistencia + aplicación en prod documentada
- [ ] Persistencia e integraciones críticas sin silencio: `console.error` estructurado sanitizado (sin `catch` vacío ni solo `console.warn`)
- [ ] Si hay base: health profundo (`/api/health` o path compatible) con conexión + esquema; 200/503; `no-store`; sin fugas

Cualquier gate rojo → no outbox `complete`.
