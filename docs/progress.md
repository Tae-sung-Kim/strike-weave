# 진행 기록

## 현재 상태 (항상 최신으로 갱신)

- 단계: 1~2주 차 회색 박스. 1단계(이동 + 조준) 완료, 화면 확인 완료(2026-12-03: 조준선이 마우스를 따라 움직임, WASD 이동, 벽 충돌 시 멈춤, 걷기 bob 확인)
- 다음 할 일: `/feature 회색 박스 2단계: 마우스 방향 공격 1타, 적 1종, 대미지 계산 함수와 테스트`(피격 hit_flash·넉백 포함)
- 사람이 할 일: 집 PC 설정(godot 래퍼, mattpocock-skills), 커밋 이메일 noreply로 변경, `.claude/settings.json` allow에 `Bash(.claude/shot.sh:*)` 추가
- 나중에 할 일:
  - [ ] 조준선이 끊겨 보이면 `_process`로 이동 (2단계)
  - [x] 플레이어 노드 구조 정리 (`Visual`/`WeaponPivot`, 걷기 bob) — 2026-12-03
  - [ ] 피격 `hit_flash` + 넉백 + 흔들림은 적·대미지가 생기는 2단계 기능 안에서 함께
  - [ ] 오브젝트 풀 (적 여러 마리, 3~6주)
  - [ ] 테스트가 많아지면 Stop hook에서 test 제외, `/test`로만 실행
  - [ ] 배포 시 `addons/gut/`, `tests/`, `.claude/` 제외 (12주)

---

## 기록

형식: 날짜 / 한 일 / 다음 할 일 / 막힌 점. 새 기록은 맨 아래에 추가한다.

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

## 2026-12-03 (하네스 구조 정리: 루프 + 그래프)
- 한 일: 기능 작업을 `/feature` 명령의 그래프(범위 → 계획🧑 → API 확인 → 구현 → 검증 루프 → 리뷰 → 기록 → 사람 확인🧑)로 명시. Stop hook을 verify + GUT test로 확장(실패 시 1회 자동 수정, 재실패 시 사람에게 알림). 첫 버전의 세션별 카운터는 session_id 파싱 버그(답변 본문 속 글자를 잡음)로 실제 hook에서 rm 오류가 나서 제거. git commit/push를 settings.json deny로 금지, CLAUDE.md에 명시.
- 다음 할 일: 회색 박스 1단계 화면 확인(집). 이후 `/feature 회색 박스 2단계`.
- 막힌 점: 없음.

## 2026-12-03 (최종 점검)
- 한 일: 문서 간 불일치 수정(GDD 검증/테스트 문구, HARNESS_PROMPT 참고용 안내, new-skill/new-enemy에 테스트·리뷰·커밋 금지 단계). godot-reviewer의 tools를 공식 형식(`Bash`)으로 수정. Stop hook이 godot 없을 때 막지 않고 알리도록 변경. CLAUDE.md에 새 PC 설정(godot 래퍼, 플러그인) 추가. CREDITS.md에 GUT 기록.
- 다음 할 일: 집 PC에서 godot 래퍼·플러그인 설정 후 회색 박스 1단계 화면 확인. 이후 `/feature 회색 박스 2단계`.
- 막힌 점: 없음.

## 2026-12-03 (코드 애니메이션 우선 규칙)
- 한 일: CLAUDE.md에 "애니메이션 원칙 (그림 최소화)" 섹션 추가(`Visual`/`WeaponPivot` 구조, 동작별 Tween·셰이더 표현, Tween `kill()`, 풀 반환 시 초기화, 적 변형). 기존 "스프라이트 시트는 AnimatedSprite2D" 문장은 "기본은 Sprite2D 한 장, 프레임 애니메이션은 꼭 필요할 때만"으로 수정. 공용 셰이더 `shaders/hit_flash.gdshader`, `shaders/palette_swap.gdshader`(색 4개, 개별 uniform) 추가. `EnemyData`에 `tint`, `palette_colors`, `visual_scale`, `is_elite` 추가. `/new-enemy`에 "기존 적 + 변형 먼저 확인" 단계, `/new-skill`에 `WeaponPivot` Tween 공격 표현, `godot-reviewer` 체크리스트에 애니메이션 4항목 추가. 그림·이펙트도 먼저 Godot 안에서(Polygon2D, Line2D, _draw, 셰이더, CPUParticles2D) 만들고 외부 그림은 묻고 추가하는 규칙 추가.
- 다음 할 일: 회색 박스 2단계에서 플레이어를 `Visual`/`WeaponPivot` 구조로 이전하고 공격 Tween 적용.
- 막힌 점: 헤드리스(더미 렌더러)는 셰이더 문법 오류를 잡지 못함(깨진 셰이더로 시험해서 확인). 셰이더는 에디터에서 화면으로 확인해야 함.

## 2026-12-03 (하네스: 화면 검사, 풀 예외)
- 한 일: `.claude/shot.sh` + `.claude/verify/shot.tscn` 추가 — 실제 렌더러(Compatibility)로 `shaders/` 전체를 컴파일하고 씬 스크린샷을 `.claude/shots/shot.png`(gitignore)에 저장. 깨진 셰이더로 exit 1, 아레나 스크린샷 정상 확인. CLAUDE.md 검증 3단계와 `/feature` 검증 루프에 반영. CLAUDE.md "성능"에 풀 예외(적 1종 한두 마리 시험은 풀 없이, `reset()` 분리), `/new-enemy`에 반영. `/feature` 범위·구현 단계에 범위 분리·애니메이션 원칙 추가.
- 다음 할 일: F5 손맛 확인 → 2단계.
- 막힌 점: `settings.json`에 `Bash(.claude/shot.sh:*)` 허용 추가는 권한 분류기가 거부함 → 사용자가 직접 추가 필요.

## 2026-12-03 (하네스 다이어트)
- 한 일: Stop hook(`stop-verify.sh`)이 게임 파일(.gd/.tscn/.tres/.gdshader)이 안 바뀌었거나 마지막 통과 때와 같으면 Godot을 띄우지 않고 건너뜀(`.claude/.verify_stamp`, gitignore). 깨진 코드는 여전히 exit 2로 막는 것 확인. `/feature` 6 리뷰: 작은 변경(스크립트 1개, 약 20줄 이하, 새 파일·씬 구조 변경 없음)은 리뷰 생략.
- 다음 할 일: `/feature 플레이어 노드 구조 정리: Visual/WeaponPivot 이전, 걷기 bob`
- 막힌 점: 없음.

## 2026-12-03 (플레이어 노드 구조 정리)
- 한 일: `player.tscn`에서 `Body`를 `Visual`(Node2D) 아래로, `AimLine`을 `WeaponPivot`(Node2D) 아래로 이동. `player.gd`에서 조준은 `WeaponPivot` 회전, 걷기 bob은 이동 시작/정지 때만 `Visual`에 반복 Tween(위로 stretch, 아래로 squash)을 걸고 정지 시 `kill()` 후 복귀. `bob_height`, `bob_half_time`, `squash_amount`는 `@export`. verify/test/shot 통과, 헤드리스로 Visual만 흔들리고 정지 시 원위치 확인. godot-reviewer 위반 없음.
- 다음 할 일: 회색 박스 2단계(공격 1타, 적 1종, 대미지). 피격 연출 넣을 때 `_kill_visual_tween()`을 공용으로 써서 bob 복귀 Tween과 겹치지 않게 한다.
- 막힌 점: 없음. 벽에 대고 키를 누르면 입력 기준이라 bob이 계속됨(회색 박스에선 허용).
