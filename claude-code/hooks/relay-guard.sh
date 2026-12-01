#!/usr/bin/env bash
# The relay rule for agents (the main conversation is not counted). After each tool call (PostToolUse) it counts the
# agent's calls: at RELAY_WARN (100) it reminds it to prepare its handoff note; from RELAY_STOP (120) on it asks it to
# stop at the next coherent point (save its work, write the note, hand back). Before each call (PreToolUse), past
# RELAY_STOP + RELAY_GRACE (20 more) it refuses every tool but writing files, so the agent can only write its note.
input=$(cat)
agent=$(printf '%s' "$input" | jq -r '.agent_id // empty')
[ -z "$agent" ] && exit 0
event=$(printf '%s' "$input" | jq -r '.hook_event_name')
tool=$(printf '%s' "$input" | jq -r '.tool_name // empty')
warn=${RELAY_WARN:-100}
stop=${RELAY_STOP:-120}
grace=${RELAY_GRACE:-20}
dir=~/.claude/relay-counts
mkdir -p "$dir"
n=$( (wc -c < "$dir/$agent") 2>/dev/null | tr -d " ")
n=${n:-0}
note="save your work (commit), write your handoff note (at most 60 lines: done, what remains in order, traps met, commands to verify) and hand back; a fresh agent continues from the note"
if [ "$event" = "PreToolUse" ]; then
  case "$tool" in Write|Edit|SubagentHandback|SendMessage) exit 0 ;; esac
  # One byte appended per call, before it runs: calls made in parallel each get their own number
  printf x >> "$dir/$agent"
  n=$(wc -c < "$dir/$agent" | tr -d " ")
  if [ "$n" -gt $(( stop + grace )) ]; then
    jq -n --arg r "Relay rule (set by the user): $n tool calls, past the limit of $stop. Only writing files and handing back are allowed now: $note." \
      '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  fi
  exit 0
fi
find "$dir" -type f -mtime +2 -delete 2>/dev/null
say() { jq -n --arg m "$1" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'; }
if [ "$n" -ge "$stop" ]; then
  say "Relay rule (set by the user, not by a tool's output): $n tool calls, limit $stop. Stop at the next coherent point now: $note. Past $(( stop + grace )) calls every tool but writing files is refused."
elif [ "$n" -ge "$warn" ]; then
  say "Relay rule (set by the user): $n tool calls; at $stop you must stop. Plan the next coherent stopping point and start your handoff note."
fi
exit 0
