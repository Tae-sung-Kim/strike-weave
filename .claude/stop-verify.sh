#!/bin/sh
# Stop hook: verify(파싱/참조) + test(GUT). 실패하면 exit 2로 Claude에게 한 번 고치게 한다.
# 이미 hook 때문에 이어서 작업 중인데(stop_hook_active) 또 실패하면, 막지 않고 사람에게 알린다(무한 루프 방지).
input=$(cat)
dir=$(dirname "$0")

# godot이 없으면 Claude가 고칠 수 있는 문제가 아니므로 막지 않고 알리기만 한다.
if ! command -v godot >/dev/null 2>&1; then
	echo '{"systemMessage":"godot이 PATH에 없어 검증을 건너뛰었습니다. CLAUDE.md의 개발 환경 항목을 보세요."}'
	exit 0
fi

ok=1
out=$("$dir/verify.sh" 2>&1) || ok=0
if [ $ok -eq 1 ]; then
	out=$("$dir/test.sh" 2>&1) || ok=0
	out=$(echo "$out" | tail -25)
fi
[ $ok -eq 1 ] && exit 0

# 진짜 키만 본다: 답변 본문 속 글자는 JSON 이스케이프(\")되어 앞에 { 나 , 가 오지 않는다.
if echo "$input" | grep -qE '[{,] *"stop_hook_active" *: *true'; then
	echo '{"systemMessage":"검증/테스트가 자동 수정 후에도 실패했습니다. /verify 또는 /test로 확인이 필요합니다."}'
	exit 0
fi
echo "[검증 실패] 원인을 고친 뒤 다시 끝내라. 테스트를 통과시키려고 테스트를 고치지 마라." >&2
echo "$out" >&2
exit 2
