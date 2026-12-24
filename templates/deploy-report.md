# [DR-ID] Deploy Report: [Nombre corto]

> **Build Report:** [BR-ID]
> **Design Package:** [DS-ID]
> **Blueprint / Bug:** [BP-ID | BUG-ID]
> **Status:** Live | On main | Blocked
> **Creado por:** Deploy Lead
> **Contrato:** git `main`, vercel dev (sin `--prod`), tag semver, prod (Actions si hay `deploy-production.yml`; si no, `vercel --prod`)
> **Bump:** patch | minor | major

## 1. Resumen

* Gitleaks en Build Report: PASS | FAIL | no corrido | evidencia ausente
* Producto (git):
* Tag semver:
* Ambientes: dev y prod | solo prod | skipped
* Vercel dev (alias `-dev`):
* Autorización prod: sí | no | skipped
* Vercel prod:
* Home (memoria):
* Push git: sí | ya estaba | skipped (playground-kit) | blocked
* Vercel dev: sí | skipped | blocked
* Tag: sí | reutilizado | skipped | blocked
* Vercel prod: sí | skipped | blocked
* Smoke post-deploy: PASS | FAIL | skipped

## 2. Git (producto)

| Repo ID | Path | SHA `main` | Remote | Commit nuevo |
|---------|------|------------|--------|--------------|
| | | | origin | sí / no |

## 3. Vercel (dev)

Deployment sin `--prod`. El alias es el host de producción con `-dev` al final de la primera etiqueta (`acme.vercel.app` → `acme-dev.vercel.app`). No es producción.

| App | Path | Deployment | Alias dev | Nota |
|-----|------|------------|-----------|------|
| | | https://…-hash.vercel.app | https://…-dev… | o skipped: no es Vercel / sin link |

## 4. Tag semver

Anotado sobre el SHA de `main`, pusheado a `origin` **antes** de publicar prod. El home no se taguea.

| Repo ID | Tag | SHA | Bump | En origin |
|---------|-----|-----|------|-----------|
| | vX.Y.Z | | patch / minor / major | sí / reutilizado / skipped |

## 5. Vercel (producción)

| App | Path | URL producción (alias) | Publicación | Smoke | Nota |
|-----|------|------------------------|-------------|-------|------|
| | | https://… | Actions `deploy-production.yml` \| `vercel --prod --yes` | PASS / FAIL / skipped | o skipped: no es Vercel / sin link |

La URL es el alias/dominio estable, no el host único con hash. Smoke: health profundo si hay base (`/api/health` o path compatible) y esquema. 500, 503, desajuste o falta de `no-store` → FAIL. Sin PASS no es Live.

## 6. Git (home — memoria del producto)

El repo donde corre el harness (`harness.project.yaml` + `memory/`). No se publica en Vercel y no lleva tag de release.

| Path | SHA `main` | Remote | Commit nuevo | Nota |
|------|------------|--------|--------------|------|
| | | origin | sí / no | o skipped: playground dentro del kit |

## 7. Qué no hizo este proceso

* No hizo push ni deploy si el gate Gitleaks del Build Report no estaba en PASS.
* No publicó prod antes del tag.
* No corrió `vercel --prod` si `deploy-production.yml` ya publica al pushear el tag.
* No hizo smoke contra la URL única del deployment (SSO).
* No dejó el deployment de dev sin el alias `-dev`.
* No trató el alias `-dev` como producción.
* No `gcloud` publish salvo pedido y landscape GCP.
* No afirma Live si la CLI de prod falló o se skipeó.
* No afirma Live si el smoke post-deploy falló o no se corrió.
* No corre migraciones solo porque hubo tag.
