#!/bin/sh
# GUT 테스트를 헤드리스로 실행한다. 설정은 .gutconfig.json (res://tests/, test_*.gd). 실패하면 exit 1.
cd "$(dirname "$0")/.." || exit 1
command -v godot >/dev/null 2>&1 || { echo "godot를 PATH에서 찾을 수 없음" >&2; exit 1; }
# 테스트끼리 같은 임시 세이브 파일을 쓰므로 한 번에 하나만 돈다. 먼저 도는 것이 끝나길 기다리고, 죽은 프로세스가 남긴 잠금은 지운다.
lock=.claude/.test_lock
waited=0
until (set -C; echo $$ > "$lock") 2>/dev/null; do
	pid=$(cat "$lock" 2>/dev/null)
	if [ -n "$pid" ] && ! kill -0 "$pid" 2>/dev/null; then rm -f "$lock"; fi
	if [ $waited -ge 120 ]; then echo "테스트 잠금이 2분 동안 안 풀림. 도는 테스트가 없으면 $lock 파일을 지우고 다시 돌린다." >&2; exit 1; fi
	sleep 1; waited=$((waited + 1))
done
trap 'rm -f "$lock"' EXIT
trap 'exit 130' INT TERM
sh .claude/refresh-classes.sh
out=$(godot --headless -s addons/gut/gut_cmdln.gd "$@" 2>&1)
code=$?
echo "$out" | grep -vE "^Godot Engine|^\s*$" | sed 's/\x1b\[[0-9;]*m//g'
exit $code
