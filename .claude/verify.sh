#!/bin/sh
# 모든 .gd 파일을 godot --headless --check-only로 파싱 검사한다. 오류가 있으면 출력하고 exit 1.
# main scene이 없어 `godot --headless --quit`가 실행 불가이므로 이 방식을 쓴다.
cd "$(dirname "$0")/.." || exit 1
command -v godot >/dev/null 2>&1 || { echo "godot를 PATH에서 찾을 수 없음" >&2; exit 1; }
fail=0
for f in $(find . -name '*.gd' -not -path './.godot/*' -not -path './addons/*'); do
	out=$(godot --headless --check-only --script "res://${f#./}" 2>&1 | grep -E "ERROR|Parse Error|at: ")
	if [ -n "$out" ]; then echo "[$f]"; echo "$out"; fail=1; fi
done
[ $fail -eq 0 ] && echo "verify OK"
exit $fail
