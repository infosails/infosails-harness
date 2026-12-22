#!/usr/bin/env node
import { readFileSync } from "node:fs";
import { pathToFileURL } from "node:url";

const SAFE_TEXT = /^[\w./@+-]{1,240}$/;
const COMMIT = /^[0-9a-f]{7,40}$/i;
const SECRETISH =
  /vercel_blob_rw_|dp\.(?:st|pt)\.|postgres(?:ql)?:\/\/|PRIVATE KEY|-----BEGIN/i;
const MAX_ROWS = 50;

export function toSafeFindings(findings) {
  if (!Array.isArray(findings)) return [];
  return findings.map((item) => ({
    file: publicText(item?.File),
    commit: publicCommit(item?.Commit),
    rule: publicText(item?.RuleID),
  }));
}

export function renderGitleaksComment(findings) {
  const rows = toSafeFindings(findings);
  if (rows.length === 0) {
    return "gitleaks no dejó hallazgos en el reporte.\n";
  }

  const shown = rows.slice(0, MAX_ROWS);
  const lines = [
    "gitleaks encontró posibles secretos. El valor no se incluye.",
    "",
    ...shown.map(
      (row) => `- tipo \`${row.rule}\` en \`${row.file}\` (commit \`${row.commit}\`)`,
    ),
  ];
  if (rows.length > shown.length) {
    lines.push("", `Hay ${rows.length - shown.length} hallazgos más.`);
  }
  return `${lines.join("\n")}\n`;
}

function publicText(value) {
  const text = typeof value === "string" ? value : "";
  if (!text || SECRETISH.test(text) || !SAFE_TEXT.test(text)) return "redacted";
  return text;
}

function publicCommit(value) {
  const text = typeof value === "string" ? value : "";
  return COMMIT.test(text) ? text : "redacted";
}

function main() {
  const reportPath = process.argv[2];
  if (!reportPath) {
    process.stderr.write("Falta la ruta del reporte JSON.\n");
    process.exit(2);
  }

  let parsed;
  try {
    parsed = JSON.parse(readFileSync(reportPath, "utf8"));
  } catch {
    process.stderr.write("No se pudo leer el reporte de gitleaks.\n");
    process.exit(1);
  }

  process.stdout.write(renderGitleaksComment(parsed));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  main();
}
