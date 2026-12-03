#!/bin/sh
# 화면 검사: 실제 렌더러로 셰이더를 컴파일하고 씬 스크린샷을 .claude/shots/shot.png로 남긴다.
# 사용: .claude/shot.sh [res://씬.tscn]   (생략하면 main scene)
# 창이 잠깐 떴다 닫힌다. 그래서 Stop hook에는 넣지 않는다. 손맛·타이밍은 못 본다.
cd "$(dirname "$0")/.." || exit 1
command -v godot >/dev/null 2>&1 || { echo "godot를 PATH에서 찾을 수 없음" >&2; exit 1; }
mkdir -p .claude/shots && touch .claude/shots/.gdignore
# --quit-after: 씬이 멈춰도 600프레임 뒤 강제 종료하는 안전장치
out=$(godot --quit-after 600 res://.claude/verify/shot.tscn -- "${1:-}" 2>&1)
code=$?
if [ $code -ne 0 ] || echo "$out" | grep -qE "ERROR"; then
	echo "$out" | grep -vE "^Godot Engine|^\s*$"
	exit 1
fi
echo "$out" | grep "^SHOT "
