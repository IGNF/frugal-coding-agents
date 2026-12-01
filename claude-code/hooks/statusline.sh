#!/bin/zsh
# Saves the status line's input (it carries rate_limits) for the session to read, prints the week's usage
input=$(cat)
print -r -- "$input" > ~/.claude/statusline-input.json
week=$(print -r -- "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty' 2>/dev/null)
five=$(print -r -- "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty' 2>/dev/null)
model=$(print -r -- "$input" | jq -r '.model.display_name // empty' 2>/dev/null)
print -r -- "${model}${week:+ · week ${week%.*} %}${five:+ · 5 h ${five%.*} %}"
