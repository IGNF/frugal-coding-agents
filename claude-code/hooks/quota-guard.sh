#!/bin/zsh
# Refuses to launch a new agent once the week's usage reaches QUOTA_CAP % (80 by default); work in flight goes on
cap=${QUOTA_CAP:-80}
week=$(jq -r '.rate_limits.seven_day.used_percentage // empty' ~/.claude/statusline-input.json 2>/dev/null)
[ -z "$week" ] && exit 0
if [ "${week%.*}" -ge "$cap" ]; then
  jq -n --arg r "Weekly usage at ${week%.*} % (cap ${cap} %): no new agent; finish the work in flight yourself." \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
