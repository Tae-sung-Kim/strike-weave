#!/bin/sh
# 검증 씬(.claude/verify/verify_all.tscn)을 실행해 모든 .gd/.tscn/.tres를 load()한다.
# 씬으로 실행하므로 autoload(Events 등)가 등록돼 있어 거짓 오류가 없고, 한 번의 실행으로 끝난다.
# 한계: 런타임 로직 오류는 못 잡는다. 그건 GUT 테스트가 맡는다.
cd "$(dirname "$0")/.." || exit 1
command -v godot >/dev/null 2>&1 || { echo "godot를 PATH에서 찾을 수 없음" >&2; exit 1; }
sh .claude/refresh-classes.sh
out=$(godot --headless res://.claude/verify/verify_all.tscn 2>&1)
code=$?
# 스크립트 파싱 오류는 load()가 null을 주지 않으므로 출력의 ERROR 줄도 실패로 본다.
if [ $code -ne 0 ] || echo "$out" | grep -q "ERROR"; then
	echo "$out" | grep -vE "^Godot Engine|^\s*$"
	exit 1
fi
echo "verify OK ($(echo "$out" | grep -o 'checked [0-9]*'))"
