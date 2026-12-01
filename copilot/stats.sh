#!/usr/bin/env bash
# What each Copilot CLI session consumed, from its events (~/.copilot/session-state/<session>/events.jsonl, records
# session.usage_record): model requests, context reached, tokens re-read from the cache, written to it, produced, AI
# credits. Same columns as claude-code/stats.sh, plus credits. Usage: stats.sh [session-state directory]
root=${1:-${COPILOT_HOME:-$HOME/.copilot}/session-state}
printf "session\ttours\tcontexte max\trelu (k)\tecrit (k)\tproduit (k)\trelu/tour (k)\trelu/produit\tcredits\n" >&2
find "$root" -name events.jsonl | while read -r f; do
  jq -rs --arg f "$(basename "$(dirname "$f")")" '
    [.[] | select(.type == "session.usage_record") | .data.usage] as $u
    | select(($u | length) > 0)
    | ($u | map(.cacheReadTokens // 0) | add) as $r
    | ($u | map(.cacheWriteTokens // 0) | add) as $w
    | ($u | map(.outputTokens // 0) | add) as $o
    | [$f, ($u | length), ($u | map(.inputTokens // 0) | max),
       ($r / 1e3 | floor), ($w / 1e3 | floor), ($o / 1e3 | floor),
       ($r / ($u | length) / 1e3 | floor), (if $o > 0 then $r / $o | floor else 0 end),
       ($u | map(.copilotUsage.totalNanoAiu // 0) | add / 1e9 * 10 | round / 10)]
    | @tsv' "$f" 2>/dev/null
done
