#!/usr/bin/env bash
# Refuses to launch a new agent past a cap of the week's usage that rises as the weekly reset nears: 80 % until 44 h before it
# (the day before, for an evening reset), 90 % until 20 h before it, 98 % after (QUOTA_CAP forces one cap). Work in flight goes on.
input=~/.claude/statusline-input.json
week=$(jq -r '.rate_limits.seven_day.used_percentage // empty' $input 2>/dev/null)
reset=$(jq -r '.rate_limits.seven_day.resets_at // empty' $input 2>/dev/null)
[ -z "$week" ] && exit 0
left=$(( ${reset:-0} - $(date +%s) ))
if [ -n "$QUOTA_CAP" ]; then cap=$QUOTA_CAP
elif [ $left -le 72000 ]; then cap=98
elif [ $left -le 158400 ]; then cap=90
else cap=80; fi
if [ "${week%.*}" -ge "$cap" ]; then
  jq -n --arg r "Weekly usage at ${week%.*} % (cap ${cap} % at $(( left / 3600 )) h from the reset): no new agent; finish the work in flight yourself." \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
