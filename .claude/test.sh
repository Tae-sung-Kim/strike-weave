#!/bin/sh
# GUT 테스트를 헤드리스로 실행한다. 설정은 .gutconfig.json (res://tests/, test_*.gd). 실패하면 exit 1.
cd "$(dirname "$0")/.." || exit 1
command -v godot >/dev/null 2>&1 || { echo "godot를 PATH에서 찾을 수 없음" >&2; exit 1; }
sh .claude/refresh-classes.sh
out=$(godot --headless -s addons/gut/gut_cmdln.gd "$@" 2>&1)
code=$?
echo "$out" | grep -vE "^Godot Engine|^\s*$" | sed 's/\x1b\[[0-9;]*m//g'
exit $code
