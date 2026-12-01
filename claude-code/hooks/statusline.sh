#!/usr/bin/env bash
# Saves the status line's input (it carries rate_limits) for the session to read, prints the week's usage
input=$(cat)
printf "%s" "$input" > ~/.claude/statusline-input.json
week=$(printf "%s" "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty' 2>/dev/null)
five=$(printf "%s" "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty' 2>/dev/null)
model=$(printf "%s" "$input" | jq -r '.model.display_name // empty' 2>/dev/null)
printf "%s\n" "${model}${week:+ · week ${week%.*} %}${five:+ · 5 h ${five%.*} %}"
