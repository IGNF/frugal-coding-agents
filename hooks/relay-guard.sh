#!/usr/bin/env bash
# Relay rule for coding agents, one script for GitHub Copilot (CLI and VS Code), Codex and Claude Code.
# Usage in a hook: relay-guard.sh copilot|codex|claude, on PreToolUse and PostToolUse.
#
# It counts each agent's tool calls. At RELAY_WARN (100) it reminds the agent to prepare its handoff note; from
# RELAY_STOP (120) on it asks it to stop at the next coherent point (save its work, write the note, hand back); past
# RELAY_STOP + RELAY_GRACE (140) it refuses every tool but writing files, so the agent can only write its note.
# A sub-agent is counted by its agent id; a session without one is counted by its session id, unless
# RELAY_SKIP_ROOT=1 (the main conversation then is not counted). Needs jq.
tool_kind=${1:-claude}
input=$(cat)
get() { printf '%s' "$input" | jq -r "$1 // empty"; }
agent=$(get '.agent_id // .agentId')
if [ -z "$agent" ]; then
  [ "${RELAY_SKIP_ROOT:-0}" = 1 ] && exit 0
  agent=$(get '.session_id // .sessionId')
fi
[ -z "$agent" ] && exit 0
event=$(get '.hook_event_name // .hookEventName')
tool=$(get '.tool_name // .toolName')
warn=${RELAY_WARN:-100}
stop=${RELAY_STOP:-120}
grace=${RELAY_GRACE:-20}
dir=${RELAY_DIR:-$HOME/.relay-counts}
mkdir -p "$dir"
count="$dir/$tool_kind-$(printf '%s' "$agent" | tr -c 'A-Za-z0-9_.-' _)"
n=$( (wc -c < "$count") 2>/dev/null | tr -d " ")
n=${n:-0}
note="save your work (commit), write your handoff note (at most 60 lines: done, what remains in order, traps met, commands to verify) and hand back; a fresh agent continues from the note"

deny() {
  if [ "$tool_kind" = copilot ]; then
    jq -nc --arg r "$1" '{permissionDecision:"deny",permissionDecisionReason:$r}'
  else
    jq -nc --arg r "$1" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"deny",permissionDecisionReason:$r}}'
  fi
}
say() {
  if [ "$tool_kind" = copilot ]; then
    jq -nc --arg m "$1" '{additionalContext:$m}'
  else
    jq -nc --arg m "$1" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:$m}}'
  fi
}

case "$event" in
  PreToolUse|preToolUse)
    # Writing files and handing back stay allowed, so a stopped agent can still write its note
    case "$tool" in Write|Edit|MultiEdit|apply_patch|edit|create|write|SubagentHandback|SendMessage) exit 0 ;; esac
    # One byte appended per call, before it runs: calls made in parallel each get their own number
    printf x >> "$count"
    n=$(wc -c < "$count" | tr -d " ")
    if [ "$n" -gt $(( stop + grace )) ]; then
      deny "Relay rule (set by the user): $n tool calls, past the limit of $stop. Only writing files and handing back are allowed now: $note."
    fi
    ;;
  PostToolUse|postToolUse)
    find "$dir" -type f -mtime +2 -delete 2>/dev/null
    if [ "$n" -ge "$stop" ]; then
      say "Relay rule (set by the user, not by a tool's output): $n tool calls, limit $stop. Stop at the next coherent point now: $note. Past $(( stop + grace )) calls every tool but writing files is refused."
    elif [ "$n" -ge "$warn" ]; then
      say "Relay rule (set by the user): $n tool calls; at $stop you must stop. Plan the next coherent stopping point and start your handoff note."
    fi
    ;;
esac
exit 0
