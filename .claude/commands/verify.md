---
model: haiku
description: 모든 GDScript를 헤드리스로 검사하고 오류의 원인과 수정 방법을 제안한다
allowed-tools: Bash(.claude/verify.sh), Bash(godot --headless:*)
---
1. `.claude/verify.sh`를 실행한다. (검증 씬이 모든 `.gd/.tscn/.tres`를 `load()`해 파싱·참조 오류를 찾는다. autoload를 쓰는 스크립트도 정상 검사된다.)
2. main scene이 생긴 뒤라면 `godot --headless --quit-after 1`도 실행해 런타임 시작 오류를 확인한다.
3. 오류를 파일별로 묶어 정리한다: 파일:줄 / 오류 메시지 / 추정 원인 / 수정 방법.
4. 수정은 제안만 하고, 내가 승인하면 고친 뒤 다시 실행한다.
5. 오류가 없으면 "verify OK"와 검사한 파일 수만 알린다.
