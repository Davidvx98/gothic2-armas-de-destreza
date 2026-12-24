#!/bin/bash
# bash pedir.sh [AD_X.png ...]: pide a Codex (Luna) las imagenes que se nombren, o las que falten. Tres tandas a la vez. EXTRA=AD_SOL.png adjunta una tercera imagen (para AD_LUNA).
cd "$(dirname "$0")"; mkdir -p registro
CODEX="${CODEX:-$(cygpath "$(powershell -NoProfile -Command "(Get-AppxPackage OpenAI.Codex).InstallLocation" | tr -d '\r')")/app/resources/codex.exe}"
"$CODEX" --version || { echo "No encuentro Codex"; exit 1; }
if [ $# -gt 0 ]; then faltan=("$@"); else mapfile -t faltan < <(cut -d' ' -f1 armas.txt | while read -r f; do [ -f "$f" ] || echo "$f"; done); fi
echo "a pedir: ${faltan[*]}"
for t in 0 1 2; do
  lista=""; for i in "${!faltan[@]}"; do [ $((i % 3)) -eq $t ] && lista+="$(grep "^${faltan[$i]} " armas.txt)"$'\n'; done
  [ -z "$lista" ] && continue
  { cat encargo.md; echo "$lista"; } | "$CODEX" exec -m gpt-6-luna -s workspace-write --skip-git-repo-check -C "$(cygpath -w "$PWD")" -i referencias/estilo_gothic2.png -i referencias/siluetas.png ${EXTRA:+-i "$EXTRA"} -o "registro/tanda$t.txt" - > "registro/tanda$t.log" 2>&1 &
done; wait; ls -la *.png
