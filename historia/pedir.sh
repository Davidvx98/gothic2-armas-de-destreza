#!/bin/bash
# bash pedir.sh: Codex (Terra, xhigh) escribe terra.json con encargo.md y la forma de esquema.json. De ahi salen los textos de scripts/AD_Historia.d
cd "$(dirname "$0")"
CODEX="${CODEX:-$(cygpath "$(powershell -NoProfile -Command "(Get-AppxPackage OpenAI.Codex).InstallLocation" | tr -d '\r')")/app/resources/codex.exe}"
"$CODEX" exec -m gpt-6.1-terra -c model_reasoning_effort=xhigh -s read-only --skip-git-repo-check -C "$(cygpath -w "$PWD")" --output-schema esquema.json -o "${1:-terra.json}" - < "${2:-encargo.md}" > terra.log 2>&1
tail -3 terra.log
