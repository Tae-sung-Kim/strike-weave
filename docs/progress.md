# 진행 기록

형식: 날짜 / 한 일 / 다음 할 일 / 막힌 점

## 2026-12-03
- 한 일: 하네스 구축 (폴더 구조, autoload 껍데기 3개, Resource 클래스 4개, `.claude/` 설정·명령·Stop hook, 문서 템플릿). GDD.md를 `docs/`로 이동. godot 래퍼(`~/bin/godot`) 추가.
- 다음 할 일: 회색 박스 1단계 (플레이어 이동 + 마우스 조준 + 빈 아레나). Input Map 액션(`move_*`, `attack`, `dodge`, `pause`) 등록 필요.
- 막힌 점: 프로젝트가 git 저장소가 아님(`git init` 필요). main scene이 없어 `godot --headless --quit`은 실패하므로 `.claude/verify.sh`(전체 .gd 파싱 검사)로 대체.
