#!/bin/sh
# Stop hook: 검증 실패 시 exit 2로 Claude에게 오류를 돌려준다. 재진입(stop_hook_active)이면 루프 방지로 통과.
grep -q '"stop_hook_active": *true' && exit 0
out=$("$(dirname "$0")/verify.sh" 2>&1) && exit 0
echo "$out" >&2
exit 2
