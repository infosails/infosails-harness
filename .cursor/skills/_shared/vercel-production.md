# Estándar de producción en Vercel

Obligatorio para **todo proyecto InfoSails publicado en Vercel**. No se excepciona en el chat. Un ADR Accepted solo puede precisar paths o nombres; no puede quitar el smoke, la migración ni el log.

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

Está prohibido silenciar un fallo de persistencia (`catch` vacío, swallow sin log, “seguir como si nada” sin rastro).

Siempre emitir un **log estructurado sanitizado**:

- Sin PII
- Sin SQL
- Sin credenciales ni URLs de conexión

Así un revisor de logs de Vercel (p. ej. @Vigilante) puede detectarlo. Si la degradación es adecuada, la entrega al usuario **sigue**; el fallo igual queda en el log. Un 503 de system por esquema desalineado no se disfraza de 200.

## Landscape (Onboard y Design)

Onboard en el seed y Design si la sección está vacía, o si la historia toca deploy, CI o datos, completan `## Operación en Vercel` y `vercel_production`. Estados: `activo` | `gap` | `no aplica` | `no verificado`.

| Control | `no aplica` cuando |
|---------|-------------------|
| `post_deploy_smoke` | El producto no se publica en Vercel |
| `schema_change_rule` | El producto no tiene base de datos |
| `persistence_logging` | El producto no persiste en base ni en otro store de escritura |

Si falta o no se pudo comprobar → `gap` / `no verificado`. No asumas `activo`. Cada control que no esté `activo` o `no aplica` va a huecos.

## Quién no cierra

- **Design** no cierra con la sección vacía o sin estado.
- **Build** no cierra un PR de esquema sin migración, test de consistencia y nota de aplicación en prod; ni con persistencia silenciada.
- **Deploy** no afirma Live si el smoke de prod falló, no se corrió, o el workflow de producción no tiene el paso.
- **Onboard** deja gap; no inventa que el smoke o las migraciones ya están.
