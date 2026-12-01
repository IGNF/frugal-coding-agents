#!/usr/bin/env bash
# Checks the relay hook without a model: it sends the hook the payloads Copilot, Codex and Claude Code send, with low
# limits (warn 2, stop 3, grace 1), and prints what the agent would receive at each call.
# Usage: ./hooks/test-relay.sh [path to relay-guard.sh]
guard=${1:-$(dirname "$0")/relay-guard.sh}
export RELAY_WARN=2 RELAY_STOP=3 RELAY_GRACE=1 RELAY_DIR=$(mktemp -d)
for kind in copilot codex claude; do
  echo "== $kind"
  for i in 1 2 3 4 5 6; do
    pre=$(printf '{"hook_event_name":"PreToolUse","session_id":"test","tool_name":"Bash","tool_input":{"command":"true"}}' | "$guard" "$kind")
    if [ -n "$pre" ]; then echo "call $i: refused -> $pre"; continue; fi
    post=$(printf '{"hook_event_name":"PostToolUse","session_id":"test","tool_name":"Bash","tool_input":{"command":"true"}}' | "$guard" "$kind")
    echo "call $i: ran${post:+ -> $post}"
  done
  w=$(printf '{"hook_event_name":"PreToolUse","session_id":"test","tool_name":"Write"}' | "$guard" "$kind")
  echo "write after the limit: ${w:-allowed}"
done
rm -rf "$RELAY_DIR"
