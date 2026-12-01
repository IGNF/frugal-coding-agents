#!/usr/bin/env bash
# What each Codex session consumed, from its rollout files (~/.codex/sessions/AAAA/MM/JJ/rollout-*.jsonl): model
# requests, context reached, tokens re-read from the cache, sent uncached, produced. Same columns as
# claude-code/stats.sh. Reads the token_count events (info.last_token_usage). Usage: stats.sh [sessions directory]
root=${1:-${CODEX_HOME:-$HOME/.codex}/sessions}
printf "fichier\ttours\tcontexte max\trelu (M)\tecrit (M)\tproduit (k)\trelu/tour (k)\trelu/produit\n" >&2
find "$root" -name 'rollout-*.jsonl' -size +20k | while read -r f; do
  jq -rs --arg f "${f#$root/}" '
    [.[] | select(.type == "event_msg" and .payload.type == "token_count") | .payload.info.last_token_usage // empty] as $u
    | select(($u | length) > 0)
    | ($u | map(.cached_input_tokens // 0) | add) as $r
    | ($u | map((.input_tokens // 0) - (.cached_input_tokens // 0)) | add) as $w
    | ($u | map(.output_tokens // 0) | add) as $o
    | [$f, ($u | length), ($u | map(.input_tokens // 0) | max),
       ($r / 1e6 | floor), ($w / 1e6 * 10 | floor / 10), ($o / 1e3 | floor),
       ($r / ($u | length) / 1e3 | floor), (if $o > 0 then $r / $o | floor else 0 end)]
    | @tsv' "$f" 2>/dev/null
done
