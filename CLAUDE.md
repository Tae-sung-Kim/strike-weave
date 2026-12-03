# CLAUDE.md

Strikeweave (가제): 2D 탑다운 액션 로그라이트. Godot 4 + GDScript, 1인 개발.
게임 이름은 바뀔 수 있다. 코드, 클래스, 경로에 게임 이름을 넣지 않는다.
이 파일은 Claude Code가 이 프로젝트에서 지켜야 할 규칙이다. 기획 문서와 충돌하면 기획 문서가 우선이고, 이 파일을 함께 고친다.

## 게임 요약

- 한 판 10~20분짜리 웨이브 아레나. 웨이브 사이에 스킬/강화를 고르고, 마지막 웨이브에서 보스와 싸운다.
- 핵심 재미: 콤보 슬롯 체인(1~5타에 스킬 배치) + 타이밍 보너스. 공격 버튼을 누를 때마다 슬롯 순서대로 발동한다.
- 공격 방향: 마우스 조준(360도). 캐릭터 몸은 4방향(또는 좌우 반전)만 쓰고, 방향은 이펙트 회전으로 표현한다.
- 무기는 하나지만 콤보 슬롯에 근접 스킬과 원거리 스킬(검기, 투척 단검, 마법탄 등)을 섞을 수 있다. 원거리 스킬은 같은 공격 모션에 투사체와 이펙트만 바꿔서 만든다.
- 무기 종류(검, 활, 지팡이 등)는 데모 이후 업데이트로 추가한다. 지금은 만들지 않지만, 추가하기 쉽게 데이터 구조를 잡는다.
- 성장: 레벨업은 판 안에서만 유지, 무기 강화는 판 밖에서 영구 유지.
- 플랫폼: PC(Windows), 가로 화면, WASD + 마우스. 게임패드는 출시 전에 추가한다.

## 세션 시작과 끝

- 작업 전에 `docs/progress.md`의 마지막 항목을 읽는다. 기획이 걸린 작업이면 `docs/GDD.md`도 읽는다.
- 작업이 끝나면 `/log`로 `docs/progress.md`에 기록한다.
- 출력 규칙이 충돌하면(플러그인의 "요약 생략" 등) 이 파일의 계획·요약 규칙이 우선한다.

## 기능 하나의 작업 흐름

메인 에이전트가 PM 겸 구현자다. 기능은 `/feature <기능>`으로 시작하고, 그 명령의 그래프를 따른다.

- 순서: 범위 → 계획(🧑 승인) → API 확인 → 구현 → 검증 루프 → 리뷰 → 기록 → 사람 확인(🧑)
- 자동 루프는 "구현 ↔ 검증/테스트"(최대 3회)와 "구현 ↔ 리뷰"(최대 2회)뿐이다. 한도를 넘으면 멈추고 사람에게 보고한다.
- 기획 결정, 계획 승인, 화면·손맛 확인, 커밋은 사람이 한다. 자동으로 다음 기능으로 넘어가지 않는다.
- **git commit과 git push는 절대 하지 않는다.** 끝나면 제안 커밋 메시지만 알려준다.

## 작업 원칙

- 한 번에 한 기능만 작업한다. 요청받지 않은 기능, 리팩터링, 파일은 추가하지 않는다.
- 작업 전에 바꿀 파일 목록과 계획을 짧게 말하고, 끝나면 무엇을 바꿨는지 요약한다.
- 범위가 커 보이면(파일 5개 이상 변경, 새 시스템 도입) 먼저 물어본다.
- 모르는 Godot API는 추측하지 말고 공식 문서 기준으로 확인한다. Godot 3 문법(`yield`, `export var`, `onready var`, `KinematicBody2D`)을 쓰지 않는다.

## 폴더 구조

```
res://
├── autoload/          # 전역 싱글톤 (RunManager, SaveManager, Events)
├── scenes/
│   ├── arena/         # 아레나 씬과 웨이브 스포너
│   ├── player/
│   ├── enemies/
│   ├── effects/       # 검기, 파티클, 셰이더 이펙트 씬
│   ├── projectiles/   # 원거리 스킬 투사체 씬
│   └── ui/            # HUD, 스킬 선택 화면, 메뉴
├── scripts/           # 씬에 붙지 않는 순수 로직 (콤보 계산, 대미지 계산)
├── data/
│   ├── skills/        # SkillData .tres
│   ├── weapons/       # WeaponData .tres
│   ├── enemies/       # EnemyData .tres
│   └── waves/         # WaveData .tres
├── resources/         # Resource 클래스 정의 (skill_data.gd 등)
├── shaders/
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── fonts/
├── tests/             # GUT 테스트
├── addons/            # 서드파티 애드온 (GUT 등). 직접 수정하지 않는다
├── docs/              # GDD.md, progress.md, HARNESS_PROMPT.md(참고용)
└── .claude/           # 하네스: settings, commands, verify.sh, verify/ (검증 씬)
```

## 아키텍처 규칙

### 진행과 전투 분리 (가장 중요)
- `RunManager`(autoload)가 한 판의 흐름을 결정한다: 다음 웨이브, 선택 화면, 보스, 종료.
- `Arena` 씬은 적 생성, 전투, 클리어 판정만 담당하고, 끝나면 시그널로 알린다. 다음에 뭘 할지 직접 결정하지 않는다.
- 나중에 방 클리어형으로 확장할 때 `RunManager`만 바꾸면 되도록 이 경계를 지킨다.

### 데이터 분리
- 스킬, 무기, 적, 웨이브의 수치는 Resource(`.tres`)로 정의한다. 코드에 숫자를 직접 박지 않는다.
- Resource 클래스는 `class_name`과 `@export`로 정의한다.
- 스킬 = `range_type`(MELEE/RANGED) + 대미지 배율 + 범위 + 효과 목록 + 이펙트 씬 + 아이콘. 원거리 스킬은 투사체 씬, 속도, 관통 수를 추가로 가진다.
- 무기 = `weapon_type` 필드를 가진다. 지금은 기본값 하나만 쓰지만 필드는 처음부터 둔다.
- 근접 히트박스와 원거리 투사체는 같은 대미지 계산 함수를 거친다. 콤보 보너스, 타이밍 보너스, 효과 적용이 근접/원거리 구분 없이 동작해야 한다.
- 밸런스 수정은 `.tres`만 고치면 되도록 만든다.

### 전투 규칙 (docs/GDD.md 확정 사항)
- 콤보 보너스는 조건(몇 번째 타에 어떤 효과/스킬)과 보너스(다음 타 배율, 추가 효과)를 `.tres`로 정의하고, 계산은 `scripts/`의 순수 함수로 둔다.
- 타이밍 보너스: 스킬마다 모션 시간을 가진다. 모션 종료 ±N초 입력은 보너스, 너무 빠른 입력은 보너스만 없고 입력은 받는다, 너무 늦으면 콤보를 1타로 리셋한다. N과 리셋 시간은 데이터로 둔다.
- 회피는 짧은 무적(약 0.2초)이 있고, 회피하면 콤보를 리셋한다.
- 선택 화면(스킬 선택, 슬롯 재배치)은 웨이브 사이에만 연다. 전투 중에는 멈추지 않는다.
- 조준은 360도 연속 각도다. 8방향으로 스냅하지 않는다.

### 통신
- 씬 사이 통신은 시그널을 쓴다. 전역 이벤트는 `Events` autoload의 시그널로 보낸다.
- 자식에서 부모를 `get_parent()`로 찾아 올라가지 않는다.

### 입력
- 입력은 Input Map 액션 이름으로만 처리한다: `move_up`, `move_down`, `move_left`, `move_right`, `attack`, `dodge`, `pause`.
- 키 코드(`KEY_W`, `MOUSE_BUTTON_LEFT`)를 코드에 직접 쓰지 않는다.

### 세이브
- 파일 접근은 `SaveManager`만 한다. 경로는 `user://save.json`.
- JSON 최상위에 `version` 필드를 둔다. 구조를 바꾸면 version을 올리고 이전 버전 변환 함수를 추가한다.
- 저장 대상은 판 밖 데이터(무기 강화 상태, 설정, 해금 정보)뿐이다. 판 진행 중 상태는 저장하지 않는다.

### 씬 파일
- `.tscn`은 단순하게 유지하고 로직은 스크립트에 둔다.
- `.tscn`을 직접 크게 고쳐야 하면 먼저 물어본다. 작은 속성 수정은 괜찮다.

## GDScript 스타일

- 정적 타입을 쓴다: `var speed: float = 200.0`, `func take_damage(amount: int) -> void:`
- 이름: 파일과 변수/함수는 `snake_case`, `class_name`은 `PascalCase`, 상수는 `UPPER_SNAKE_CASE`, 시그널은 과거형(`enemy_died`, `wave_cleared`).
- 노드 참조는 `@onready var sprite: Sprite2D = $Sprite2D` 형태로 맨 위에 모은다.
- 에디터에서 조정할 값은 `@export`로 노출한다.
- 한 스크립트가 300줄을 넘으면 분리를 제안한다.

## 렌더링과 픽셀 아트 설정

- 렌더러는 Compatibility를 쓴다 (itch.io 웹 데모 대비). Forward+ 전용 기능을 쓰지 않는다.
- 파티클은 Compatibility에서 동작하는지 확인하고, 문제가 있으면 `CPUParticles2D`로 바꾼다.

- 프로젝트 설정: 기본 텍스처 필터 `Nearest`, stretch mode `canvas_items`(또는 `viewport`), integer scale 사용.
- 기본 해상도는 640x360 기준.
- 스프라이트 시트는 `AnimatedSprite2D` + `SpriteFrames`로 쓴다.
- 강화 단계별 무기 표현은 새 스프라이트가 아니라 셰이더 파라미터, 파티클, `Line2D` 궤적으로 바꾼다.

## 성능

- 적은 동시에 수백 마리가 나올 수 있다. 적, 투사체(플레이어와 적 모두), 이펙트는 오브젝트 풀링을 쓴다.
- 투사체는 화면 밖으로 나가거나 수명이 끝나면 풀로 돌려보낸다.
- `_process`/`_physics_process`에서 `get_node`, `find_child`, 매 프레임 할당을 피한다.

## 검증

작업이 끝나면 반드시 확인한다.

1. 헤드리스로 스크립트·씬·리소스 오류 확인 (검증 씬이 모든 `.gd/.tscn/.tres`를 load한다. Stop hook도 같은 명령을 쓴다):
   ```bash
   .claude/verify.sh
   ```
2. 핵심 로직(콤보 계산, 대미지 계산, 세이브 변환)을 바꿨으면 GUT 테스트를 추가하고 실행한다:
   ```bash
   .claude/test.sh
   ```
   테스트는 `tests/test_*.gd`, `extends GutTest`. GUT(9.7.1)는 `addons/gut/`에 있다.
3. 헤드리스로 확인할 수 없는 것(화면, 손맛)은 사람이 확인할 항목으로 요약에 따로 적는다.
4. 오류가 있으면 고친 뒤 다시 확인하고, 확인 결과를 요약에 적는다.

## 개발 환경

- Windows, Claude Code CLI는 Git Bash에서 실행한다.
- 경로는 `res://` 기준으로 쓴다. 절대 경로를 코드에 넣지 않는다.
- Godot 4.7.x, `godot` 명령이 PATH에 있어야 한다. 새 PC에서는 `~/bin/godot` 래퍼를 만든다 (실행 파일 경로는 래퍼에만 둔다):
  ```sh
  printf '#!/bin/sh\nexec "/d/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe" "$@"\n' > ~/bin/godot && chmod +x ~/bin/godot
  ```
  콘솔 버전(`_console.exe`)을 써야 헤드리스 출력이 보인다. `godot`이 없으면 Stop hook은 검사를 건너뛰고 알린다.
- Claude Code 플러그인: `mattpocock-skills@claude-plugins-official` (grill-me, grilling). 사용자 범위 설치라 PC마다 `claude plugin install`이 필요하다.

## 하지 말 것

- 온라인, 멀티플레이, 서버 기능을 추가하지 않는다.
- 기존 게임의 이름, 캐릭터, 세계관, 에셋을 쓰지 않는다. 모든 이름과 에셋은 오리지널이다.
- 라이선스를 확인하지 않은 에셋을 추가하지 않는다. 에셋을 추가하면 `assets/CREDITS.md`에 출처와 라이선스를 적는다.
