# 진행 기록

형식: 날짜 / 한 일 / 다음 할 일 / 막힌 점

## 2026-12-03
- 한 일: 하네스 구축 (폴더 구조, autoload 껍데기 3개, Resource 클래스 4개, `.claude/` 설정·명령·Stop hook, 문서 템플릿). GDD.md를 `docs/`로 이동. godot 래퍼(`~/bin/godot`) 추가.
- 다음 할 일: 회색 박스 1단계 (플레이어 이동 + 마우스 조준 + 빈 아레나). Input Map 액션(`move_*`, `attack`, `dodge`, `pause`) 등록 필요.
- 막힌 점: 프로젝트가 git 저장소가 아님(`git init` 필요). main scene이 없어 `godot --headless --quit`은 실패하므로 `.claude/verify.sh`(전체 .gd 파싱 검사)로 대체.

## 2026-12-03 (설계 점검)
- 한 일: grill-me로 GDD 미정 항목과 전투 설계 15개 결정을 확정해 `docs/GDD.md`(확정 사항 표, 재미 검증 기준)와 `CLAUDE.md`(전투 규칙, GUT 확정)에 반영. project.godot에 Input Map 7개, 640x360 + integer scale, Nearest 필터, 충돌 레이어 이름 5개 추가. 첫 커밋 후 push.
- 다음 할 일: 회색 박스 1단계 (플레이어 이동 + 마우스 조준 + 빈 아레나).
- 막힌 점: 없음. 확인 필요: 재미 검증 기준 ③을 2주 차 기준(고정 3타 콤보)으로 조정함, 선택 화면을 웨이브 사이로 통일함.
