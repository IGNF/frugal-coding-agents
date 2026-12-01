#!/usr/bin/env bash
# Counts each agent's tool calls (the main conversation is not counted). Near RELAY_WARN (100) it reminds the agent to
# prepare its handoff note; from RELAY_STOP (120) on, after every call, it tells the agent to stop at the next coherent
# point: save its work, write the handoff note, hand back. A fresh agent continues from the note.
input=$(cat)
agent=$(printf '%s' "$input" | jq -r '.agent_id // empty')
[ -z "$agent" ] && exit 0
warn=${RELAY_WARN:-100}
stop=${RELAY_STOP:-120}
dir=~/.claude/relay-counts
mkdir -p "$dir"
find "$dir" -type f -mtime +2 -delete 2>/dev/null
n=$(( $(cat "$dir/$agent" 2>/dev/null || echo 0) + 1 ))
printf '%s' "$n" > "$dir/$agent"
say() { jq -n --arg m "$1" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'; }
if [ "$n" -ge "$stop" ]; then
  say "Relay rule: you have made $n tool calls (limit $stop). Stop at the next coherent point now: save your work (commit), write your handoff note (at most 60 lines: done, what remains in order, traps met, commands to verify) and hand back. A fresh agent will continue from the note; going on costs more with every call."
elif [ "$n" -eq "$warn" ]; then
  say "Relay rule: $n tool calls made; at $stop you must stop. Plan the next coherent stopping point and start your handoff note."
fi
exit 0
