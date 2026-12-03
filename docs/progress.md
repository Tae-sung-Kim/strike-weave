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

## 2026-12-03 (회색 박스 1단계)
- 한 일: 플레이어(`scenes/player/`, 사각형 + 조준선 `Line2D`, `move_*` 이동), 빈 아레나(`scenes/arena/`, 벽 4개), main scene 등록. 헤드리스에서 이동/벽 충돌/조준 각도 동작 확인.
- 다음 할 일: 직접 F5로 실행해 체감 확인. 이후 공격 1타(마우스 방향 히트박스)와 적 1종.
- 막힌 점: 없음. 시각 확인(화면 표시)은 아직 사람이 안 봄.

## 2026-12-03 (하네스 점검)
- 한 일: verify.sh를 검증 씬 방식(`.claude/verify/verify_all.tscn`)으로 교체 — autoload 참조 거짓 오류 해결, .tscn/.tres까지 검사. CLAUDE.md에 세션 시작/끝 규칙, 출력 규칙 우선순위, 폴더 구조(addons, docs, .claude) 추가. HARNESS_PROMPT.md를 docs/로 이동(참고용 표시). .gitignore 보강. project.godot 편집은 ask로 설정.
- 다음 할 일: 회색 박스 1단계 화면 확인(집에서). GUT 설치. 커밋 이메일을 noreply로 변경(사용자).
- 막힌 점: 없음.
- 추가: GUT 9.7.1 설치(`addons/gut`, MIT), `.claude/test.sh`와 `/test`, 에이전트 `godot-reviewer`(규칙 리뷰)·`godot-docs`(API 확인), CLAUDE.md에 기능별 작업 흐름 8단계. 리뷰어로 회색 박스 1단계 검토 → 위반 없음.
