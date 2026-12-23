# Deploy reports

Informes `DR-*.md` del **Deploy Lead**.

Contrato: git `main` (producto + home), vercel dev (sin `--prod`), tag semver, prod (Actions si hay `deploy-production.yml`; si no, `vercel --prod`) y smoke post-deploy contra el alias (health/system; esquema si hay base). El home no se publica ni se taguea. Sin smoke PASS no es Live.
