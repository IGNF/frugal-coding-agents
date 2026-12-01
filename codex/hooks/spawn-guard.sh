#!/usr/bin/env bash
# Hook PreToolUse de Codex : refuse de lancer plus de SPAWN_CAP sous-agents (5 par défaut) dans une même session.
# Remplace, en plus limité, le blocage au quota de claude-code/hooks/quota-guard.sh : Codex ne donne pas l'usage aux
# hooks. Demande jq. À copier dans ~/.codex/hooks/ et à rendre exécutable.
set -euo pipefail

cap="${SPAWN_CAP:-5}"
session="$(jq -r '.session_id // "inconnue"')"
dir="${TMPDIR:-/tmp}/codex-spawn-guard"
mkdir -p "$dir"
file="$dir/$session"
count="$(cat "$file" 2>/dev/null || echo 0)"

if [ "$count" -ge "$cap" ]; then
  jq -n --arg r "Plafond de $cap sous-agents atteint dans cette session. Écrire la note de relais et ouvrir une nouvelle session." \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  exit 0
fi
echo $((count + 1)) > "$file"
