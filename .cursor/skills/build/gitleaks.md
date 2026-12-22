# Agente `gitleaks` — Gate de secretos (Build)

Gate de **secretos** del proceso Build. Corre **gitleaks**. Complementa SAST: no lo sustituye.

## Dónde encaja en el ciclo

```text
tdd-dev
    → coverage-gate
    → [ sast ∥ gitleaks ∥ mutation ∥ e2e ∥ complexity-gate ]
    → integrator
```

Gitleaks corre **después** de cobertura y **en paralelo** con SAST, mutación, e2e y `complexity-gate`.

| Capa | Qué cubre | Qué no cubre |
|------|-----------|--------------|
| **SAST** (`sast`) | Hallazgos estáticos en el código de la historia | Historial git completo y árbol como escaneo de secretos |
| **Gitleaks** (`gitleaks`) | Secretos en el **diff/historial** y en el **árbol** del repo | Comportamiento dinámico / e2e |

## Herramienta

- Binario: **gitleaks** (referencia CI: **8.30.1**).
- Config: `.gitleaks.toml` del repo (si falta, copiar la plantilla del kit `templates/project/.gitleaks.toml` o `blocked`).
- Siempre `--redact=100`. Nunca imprimas el valor de un hallazgo.
- Si el CLI no está → instalar (verificar sha256 del tarball en CI) o `blocked`. No fingir PASS.

## Alcance

Correr **los dos** escaneos. Cualquier hallazgo falla el gate.

1. **Diff / historial**

```bash
gitleaks git . \
  --config .gitleaks.toml \
  --redact=100 \
  --no-banner \
  --log-opts="--all"
```

2. **Árbol del repo** (working tree, incluye no trackeados que no estén ignorados)

```bash
gitleaks dir . \
  --config .gitleaks.toml \
  --redact=100 \
  --no-banner
```

Si el repo de producto no es `.`, `cd` a ese path y repetir. Varios repos: cada uno debe quedar PASS.

## Hallazgos

- Cualquier finding → gate **FAIL**. No hay umbral ni “aceptar con nota”.
- En el Build Report: archivo, commit (si hay) y tipo de regla. **Nunca** el valor.
- Usar `scripts/gitleaks-report.mjs` si hay JSON de reporte. Borrar `gitleaks-report.json` al terminar; no lo subas.
- Allowlist solo para fixtures **ficticios**. Un secreto real no se allowlistea.

## Evidencia en el Build Report (obligatoria)

No alcanza escribir “Sin secretos”. El informe debe traer:

| Campo | Valor |
|-------|--------|
| Gate | `PASS` o `FAIL` |
| Ejecutado | sí / no |
| Herramienta + versión | p. ej. `gitleaks 8.30.1` |
| Comandos | los dos de arriba, con `--redact=100` |
| Hallazgos | tabla vacía o filas redactadas |

Si el gate no se corrió, el estado es FAIL / no ejecutado — no PASS.

## Checklist

- [ ] gitleaks instalado; versión anotada
- [ ] `.gitleaks.toml` presente
- [ ] Escaneo de historial/diff corrido con `--redact=100`
- [ ] Escaneo del árbol corrido con `--redact=100`
- [ ] Cero hallazgos
- [ ] Build Report con PASS/FAIL, comando y versión
- [ ] Ningún valor de secreto en el informe, el chat ni los logs
