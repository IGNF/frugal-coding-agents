#!/usr/bin/env bash
# Optional. Refuses to launch a new agent once the week's usage reaches QUOTA_CAP percent (90 by default); work in
# flight goes on. Reads the usage the status line (statusline.sh) saves; Claude Code subscriptions only.
input=~/.claude/statusline-input.json
week=$(jq -r '.rate_limits.seven_day.used_percentage // empty' $input 2>/dev/null)
[ -z "$week" ] && exit 0
cap=${QUOTA_CAP:-90}
if [ "${week%.*}" -ge "$cap" ]; then
  jq -nc --arg r "Weekly usage at ${week%.*} % (cap ${cap} %): no new agent; finish the work in flight yourself." \
    '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
fi
exit 0
