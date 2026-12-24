# Estándar de producción en Vercel

Obligatorio para **todo proyecto InfoSails publicado en Vercel**. No se excepciona en el chat. Un ADR Accepted solo puede precisar paths o nombres; no puede quitar el smoke, la migración, el log ni el health profundo.

Nació para que un desfase entre el código y el esquema de producción (tabla o columnas que el deploy asume y la base aún no tiene) no quede en silencio ni tumbe la entrega al usuario sin rastro.

Guías que lo aplican: Design [architecture-principles.md](../design/architecture-principles.md) · Build [standards.md](../build/standards.md) · Deploy [vercel.md](../deploy/vercel.md) · Onboard [SKILL.md](../onboard/SKILL.md).

Plantillas de proyecto: `templates/project/.github/workflows/deploy-production.yml` y `templates/project/scripts/post-deploy-smoke.sh`. `infosails-init` / `infosails-update` las copian **solo si faltan**.

## 1. Smoke obligatorio después del deploy de producción

En el workflow de producción (`.github/workflows/deploy-production.yml` o el equivalente del repo) tiene que haber un paso **después** del deploy que:

1. Consulte los endpoints de health / system del entorno recién publicado.
2. Si el proyecto usa base de datos, valide que el esquema vivo coincide con el que el código espera.
3. **Falle el workflow** si algún endpoint responde **500**, **503**, o si hay **desajuste de esquema**.

El Deploy Lead corre el mismo criterio contra el **dominio/alias de producción** y lo anota en el Deploy Report. Sin smoke en PASS no se afirma Live.

Si falta el workflow o el paso: `gap` en el landscape. No se asume que existe.

### URL del smoke

El smoke apunta al **dominio o alias de producción**, nunca a la URL única del deployment (`https://<app>-<hash>-<team>.vercel.app`).

En proyectos InfoSails con Standard Protection, esa URL única responde **302** a `vercel.com/sso-api` si el smoke la consulta sin bypass. El 302 no prueba health ni esquema; un smoke contra el hash falla o miente.

Orden para resolver la URL:

1. `vars.PRODUCTION_BASE_URL` si está definida.
2. Si no, la URL de la línea `Aliased:` de la salida de `vercel deploy --prod`.
3. Si no hay ninguna de las dos: **fallar cerrado** pidiendo configurar `vars.PRODUCTION_BASE_URL` (o el alias de producción del proyecto).

No uses la última `https://` de la salida: suele ser el host único con hash.

En la plantilla, `HAS_DATABASE` arranca en `"0"`. Si el producto tiene base, ponerlo en `"1"` (o definir `SCHEMA_CHECK_PATH`) para que el smoke falle ante desajuste de esquema.

No imprimas secretos, tokens ni URLs de conexión. El smoke puede usar un Bearer u otro secreto de system check: solo el **nombre** de la variable, nunca el valor.

### Quién publica producción

Si el repo tiene `.github/workflows/deploy-production.yml` (o el equivalente que publica al pushear el tag), la publicación a producción la ejecuta **solo** GitHub Actions cuando se pushea el tag semver. El Deploy Lead **no** corre `vercel --prod` además: eso publicaría dos veces.

Si el repo **no** tiene ese workflow, el Deploy Lead publica con `vercel --prod --yes` después del tag, y el smoke usa el alias de producción (no la URL única).

## 2. Cambio de esquema de base de datos

Todo PR que modifique modelos o esquemas (`schema.ts`, `sql/*.sql`, Drizzle, Prisma u otro ORM / SQL) incluye **las tres** cosas:

| Requisito | Qué cuenta |
|-----------|------------|
| Migración **idempotente** | Se puede aplicar más de una vez sin romper (p. ej. `IF NOT EXISTS`, guards). Va en el mismo PR que el modelo. |
| Test **determinista** de consistencia | Compara esquema/código con las migraciones SQL. Falla si el código espera una columna o tabla que las migraciones no crean. |
| Aplicación en **producción** documentada | Cómo y cuándo se aplica **antes o durante** el deploy. En InfoSails el deploy por tag **no** corre migraciones solo, salvo un flujo explícito y aprobado. |

`db push` u otro atajo sin migración versionada **no** cierra este punto.

Build no marca `complete` si el diff toca esquema y falta cualquiera de los tres. Design lo deja escrito en el Design Package (§ Datos) cuando la historia cambia el modelo.

## 3. Observabilidad sin silencio

Está prohibido silenciar un fallo de persistencia o de una **integración crítica** (`catch` vacío, swallow sin log, `console.warn` como único rastro, “seguir como si nada”).

Cada fallo de escritura a la base, de persistencia o de integración crítica emite **`console.error` estructurado** con campos seguros:

- `event` u `operation` (qué se intentó)
- código de error **sanitizado** (p. ej. `ECONNREFUSED`, código del driver; nunca el mensaje crudo si trae SQL, URL o PII)
- `correlationId` o `requestId` si el request lo trae

Prohibido en ese log y en la respuesta HTTP:

- PII (nombre, email, teléfono, documento, dirección, datos de pago, identificadores de cliente)
- tokens, secretos, payloads con datos personales
- SQL crudo, stack traces hacia el cliente
- credenciales ni URLs de conexión

Así un revisor de logs de Vercel (p. ej. @Vigilante) y la revisión de PR / @Auditor pueden detectarlo. Si la degradación es adecuada, la entrega al usuario **sigue**; el fallo igual queda en el log. Un 503 de system o de health por esquema desalineado no se disfraza de 200.

Integración crítica: base de datos, auth, colas, pagos, storage de escritura, o cualquier dependencia cuyo fallo deje al producto sin poder cumplir el flujo principal. El landscape lista cuáles aplican.

## 4. Health profundo (`/api/health`) si hay base

Todo proyecto **con base de datos** expone un health **profundo**. Path canónico para trabajo nuevo: **`/api/health`**.

Compatibilidad: si el producto ya tiene `/api/health` o `/health`, se conserva ese path para los consumidores actuales y se le aplica este contrato. Si el consumidor ya usa `/api/system/health`, ese path sigue válido **siempre que** haga las mismas comprobaciones profundas (conexión + esquema). Documentar el path vivo en el landscape. No se borra un path existente solo para renombrarlo.

### Qué valida

1. **Conexión** a la base con una lectura liviana (p. ej. `SELECT 1`).
2. **Esquema / migraciones esperadas**: p. ej. `_prisma_migrations` sin migraciones fallidas ni pendientes respecto del repo, y/o verificación de solo lectura de tablas críticas. Drizzle u otro ORM: el journal o tabla de migraciones equivalente, o las tablas que el código asume.

Timeout, error de conexión, error de consulta o drift de esquema → el servicio está degradado.

### Contrato HTTP y seguridad

| Caso | Respuesta |
|------|-----------|
| Sano | **200** |
| Degradado (conexión, consulta, timeout, drift) | **503** (fail-closed) |

- Header **`Cache-Control: no-store`** en ambas respuestas.
- Fail-closed: cualquier error de conexión, de consulta, timeout o drift responde 503. No se responde 200 “porque el proceso HTTP vive”.
- La respuesta HTTP **nunca** incluye credenciales, URLs de conexión, stack traces, errores SQL crudos ni PII.
- El detalle sanitizado queda en el servidor con `console.error` estructurado (§ 3).

### Público o autenticado

Evaluar según el patrón del repo:

- Si el endpoint es **público** (uptime / monitoring): el cuerpo es un estado mínimo seguro, p. ej. `{ "status": "ok" }` o `{ "status": "degraded" }`. Sin detalle interno.
- Si el repo ya protege el system check con Bearer (`SYSTEM_CHECK_SECRET` u otro secreto documentado **solo por nombre**): se mantiene esa autenticación. El smoke usa el mismo secreto. Un 401 no es health sano.

El smoke post-deploy (§ 1) consulta este path (o el path compatible documentado). Con `HAS_DATABASE=1`, 503 o falta de `Cache-Control: no-store` hacen fallar el smoke.

Sin base de datos: `deep_health` = `no aplica`. Un health superficial de proceso puede existir; no sustituye este contrato cuando hay base.

## Landscape (Onboard y Design)

Onboard en el seed y Design si la sección está vacía, o si la historia toca deploy, CI o datos, completan `## Operación en Vercel` y `vercel_production`. Estados: `activo` | `gap` | `no aplica` | `no verificado`.

| Control | `no aplica` cuando |
|---------|-------------------|
| `post_deploy_smoke` | El producto no se publica en Vercel |
| `schema_change_rule` | El producto no tiene base de datos |
| `persistence_logging` | El producto no persiste en base ni en otro store de escritura, y no tiene integraciones críticas |
| `deep_health` | El producto no tiene base de datos |

Si falta o no se pudo comprobar → `gap` / `no verificado`. No asumas `activo`. Cada control que no esté `activo` o `no aplica` va a huecos.

## Checklist de revisión (PRs y @Auditor)

Obligatoria en cada PR que toque persistencia, integraciones críticas, health o esquema, y para @Auditor:

- [ ] Ningún `catch` vacío ni swallow de error de escritura / persistencia / integración crítica
- [ ] Ningún `console.warn` como único rastro de ese fallo
- [ ] Cada fallo deja `console.error` estructurado: `event`/`operation`, código sanitizado, `correlationId`/`requestId` si hay
- [ ] El log no lleva PII, tokens, secretos, payloads personales ni URLs de conexión
- [ ] Si hay base: existe health profundo (`/api/health`, o `/health` / `/api/system/health` compatible) con lectura de conexión y verificación de esquema/migraciones
- [ ] Health: 200 sano, 503 degradado, `Cache-Control: no-store`, fail-closed
- [ ] Health: la respuesta no filtra secretos, SQL, stacks ni PII
- [ ] Path y auth (público mínimo vs Bearer del repo) documentados en landscape
- [ ] Smoke post-deploy consulta ese path; 500/503/desajuste = no Live

## Quién no cierra

- **Design** no cierra con la sección vacía o sin estado.
- **Build** no cierra un PR de esquema sin migración, test de consistencia y nota de aplicación en prod; ni con persistencia o integración crítica silenciada (`catch` vacío o solo `console.warn`); ni, si hay base, sin health profundo conforme a § 4.
- **Deploy** no afirma Live si el smoke de prod falló, no se corrió, o el workflow de producción no tiene el paso.
- **Onboard** deja gap; no inventa que el smoke, las migraciones o el health profundo ya están.
- **@Auditor** y la revisión de PR usan la checklist de arriba; un ítem en rojo no se da por cerrado.
