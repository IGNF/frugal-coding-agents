#!/usr/bin/env bash
# What each session and agent of Claude Code consumed, from its transcripts: turns, context reached, tokens re-read
# from the cache, written to it, produced. Usage: stats.sh [project directory under ~/.claude/projects] (default: all)
root=~/.claude/projects${1:+/$1}
printf "fichier\ttours\tcontexte max\trelu (M)\tecrit (M)\tproduit (k)\trelu/tour (k)\trelu/produit\n" >&2
find $root -name '*.jsonl' -size +20k | while read -r f; do
  jq -rs --arg f "${f#$root/}" '
    [.[] | select(.type == "assistant") | .message.usage // empty] as $u
    | select(($u | length) > 0)
    | ($u | map(.cache_read_input_tokens // 0) | add) as $r
    | ($u | map(.cache_creation_input_tokens // 0) | add) as $w
    | ($u | map(.output_tokens // 0) | add) as $o
    | [$f, ($u | length),
       ($u | map((.cache_read_input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.input_tokens // 0)) | max),
       ($r / 1e6 | floor), ($w / 1e6 * 10 | floor / 10), ($o / 1e3 | floor),
       ($r / ($u | length) / 1e3 | floor), (if $o > 0 then $r / $o | floor else 0 end)]
    | @tsv' $f 2>/dev/null
done
