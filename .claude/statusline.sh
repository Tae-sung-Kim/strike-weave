#!/bin/bash
# Claude Code status line: model | branch | ctx% | cost | 5h/7d limits
input=$(cat)
if ! command -v jq >/dev/null 2>&1; then
  echo "statusline: jq missing"
  exit 0
fi
model=$(echo "$input" | jq -r '.model.display_name // "?"')
dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
branch=""
if [ -n "$dir" ]; then
  branch=$(git -C "$dir" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
fi
if [ -n "$branch" ]; then
  # ~N = files not committed, ↑N = commits not pushed, ↓N = commits to pull (as of last fetch)
  dirty=$(git -C "$dir" --no-optional-locks status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  [ "$dirty" -gt 0 ] && branch="$branch ~$dirty"
  if ab=$(git -C "$dir" rev-list --left-right --count '@{u}...HEAD' 2>/dev/null); then
    read -r behind ahead <<< "$ab"
    [ "$ahead" -gt 0 ] && branch="$branch ↑$ahead"
    [ "$behind" -gt 0 ] && branch="$branch ↓$behind"
  fi
fi
ctx=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')
h5=$(echo "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty')
d7=$(echo "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty')

out="$model"
[ -n "$branch" ] && out="$out | $branch"
[ -n "$ctx" ] && out="$out | ctx $(printf '%.0f' "$ctx")%"
[ -n "$cost" ] && out="$out | \$$(printf '%.2f' "$cost")"
lim=""
[ -n "$h5" ] && lim="5h $(printf '%.0f' "$h5")%"
[ -n "$d7" ] && lim="${lim:+$lim }7d $(printf '%.0f' "$d7")%"
[ -n "$lim" ] && out="$out | $lim"
pt=$(bash "$HOME/.claude/ponytail-statusline.sh" 2>/dev/null)
[ -n "$pt" ] && out="$out | $pt"
echo "$out"
