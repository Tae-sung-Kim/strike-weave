# CLAUDE.md

Strikeweave (가제): 2D 탑다운 액션 로그라이트. Godot 4 + GDScript, 1인 개발.
게임 이름은 바뀔 수 있다. 코드, 클래스, 경로에 게임 이름을 넣지 않는다.
이 파일은 Claude Code가 이 프로젝트에서 지켜야 할 규칙이다. 기획 문서와 충돌하면 기획 문서가 우선이고, 이 파일을 함께 고친다.

## 게임 요약

- 한 판 10~20분짜리 웨이브 아레나. 단계가 끝나면 바로 다음 단계로 이어지고, 마지막 웨이브에서 보스와 싸운다.
- 핵심 재미: 스킬 순서 콤보. 평타(Space)는 고정 대미지, 스킬 5칸(Q/W/E/R/F)은 쿨타임이 있고, 같은 적에게 제한 시간 안에 이어 맞힌 스킬의 태그 순서(예: 베기→찌르기 ×1.5, 찌르기→베기 ×0.7, 얼음→불 ×2)로 대미지가 늘거나 줄어든다. 스킬은 태그를 여러 개 가질 수 있다(불 베기 = 베기 + 불).
- 공격 방향: 마우스 조준(360도). 캐릭터 몸은 4방향(또는 좌우 반전)만 쓰고, 방향은 이펙트 회전으로 표현한다.
- 무기는 하나지만 스킬 칸에 근접 스킬과 원거리 스킬(검기, 투척 단검, 마법탄 등)을 섞을 수 있다. 원거리 스킬은 같은 공격 모션에 투사체와 이펙트만 바꿔서 만든다.
- 무기 종류(검, 활, 지팡이 등)는 데모 이후 업데이트로 추가한다. 지금은 만들지 않지만, 추가하기 쉽게 데이터 구조를 잡는다.
- 성장: 판 안 레벨업은 없다. 성장은 판 밖에서 영구 유지(무기·스킬 강화, 룬, 장신구).
- 플랫폼: PC(Windows), 가로 화면, 마우스(좌클릭 이동, 우클릭 회피, 조준) + 키보드(Space 평타, Q/W/E/R/F 스킬). 게임패드는 출시 전에 추가한다.

## 세션 시작과 끝

- 작업 전에 `docs/progress.md` 맨 위 "현재 상태"를 읽는다. 기획이 걸린 작업이면 `docs/GDD.md`도 읽는다.
- 작업이 끝나면 `/log`로 기록하고 "현재 상태"를 갱신한다.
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
├── translations/      # strings.csv (키, 한국어, 영어)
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
- 콤보 규칙(앞 태그 → 뒤 태그 → 배율)과 제한 시간은 `.tres`로 정의하고, 계산은 `scripts/`의 순수 함수로 둔다. 적마다 마지막에 맞은 스킬과 시각을 기억한다. 평타는 콤보에 영향을 주지 않는다.
- 스킬마다 쿨타임을 데이터로 가진다. 원거리 스킬은 날아가는 시간 1초 이하.
- 최종 배율 = 순서 콤보 배율 × 적 속성 상성 배율, 0.5~3.0으로 자른다(범위는 데이터). 태그·속성·규칙은 모두 `.tres`라 코드 수정 없이 추가한다. 자세한 결정은 `docs/GDD.md` 확정 사항.
- 회피는 짧은 무적(약 0.2초)이 있다.
- 선택 화면(문 선택 등)은 웨이브 사이에만 연다. 전투 중에는 멈추지 않는다. 스킬 칸 재배치는 메인 메뉴에서 한다.
- 조준은 360도 연속 각도다. 8방향으로 스냅하지 않는다.

### 통신
- 씬 사이 통신은 시그널을 쓴다. 전역 이벤트는 `Events` autoload의 시그널로 보낸다.
- 자식에서 부모를 `get_parent()`로 찾아 올라가지 않는다.

### 입력
- 입력은 Input Map 액션 이름으로만 처리한다: `move_to`(좌클릭), `attack`(Space, 누르고 있으면 연속), `dodge`(우클릭), `pause`(Esc), 스킬 칸 `skill_1`~`skill_5`(Q/W/E/R/F, 최대 5칸).
- 키 코드(`KEY_W`, `MOUSE_BUTTON_LEFT`)를 코드에 직접 쓰지 않는다.
- 키 설정(`scripts/keybinds.gd`, `scenes/ui/keybind_screen.gd`): 이동·평타·스킬 1~5·회피·방향 이동 4키를 바꿀 수 있다. 조작 방식 프리셋(마우스 이동/키보드 이동 WASD·평타 J)이 있다. 게임패드 버튼(평타·스킬 1~5·회피)도 바꿀 수 있다(`scripts/padbinds.gd`, 설정 `padbinds`, 스틱·Start는 고정)(키 또는 좌·우클릭·가운데 클릭·옆 버튼). 쓰던 입력을 고르면 서로 맞바꾼다(이동이 항상 어딘가에 남는다). 값은 설정 `keybinds`에 저장하고 Input Map에 덮어쓴다. Esc(`pause`)는 고정.

### 세이브
- 파일 접근은 `SaveManager`만 한다. 경로는 `user://save.dat`(Godot 내장 암호화 `open_encrypted_with_pass`, 직전 정상본 `.bak`). 디버그 실행(에디터 F5)에서만 평문 사본 `user://save.json`을 같이 쓰고, 그것이 더 새로우면(손으로 고쳤으면) 그것을 읽는다. 테스트 세이브는 이 평문 사본을 고쳐서 만든다. 내보낸 게임은 평문을 읽지 않는다.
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
- 화면에 보이는 글자(버튼, 라벨, 카드, 알림)는 코드나 `.tscn`에 한글·영어를 직접 쓰지 말고 번역 키로 쓴다. 키와 번역은 `translations/strings.csv`(keys,ko,en)에만 추가하고, 코드는 `tr()`로 읽는다. 키만 들어가는 정적 글자(버튼·라벨·항목)는 `text = "KEY"`처럼 키를 그대로 넣어야 언어를 바꿀 때 자동으로 바뀐다(`tr()`로 미리 바꿔 넣으면 처음 언어로 굳는다). 형식 문자열(`%`)은 열 때 다시 채운다. 고친 뒤 `godot --headless --import`로 번역 파일을 다시 만든다. 스킬·속성·태그·적 이름도 데이터에는 키(`display_name`)만 둔다.

## 렌더링과 픽셀 아트 설정

- 렌더러는 Compatibility를 쓴다 (itch.io 웹 데모 대비). Forward+ 전용 기능을 쓰지 않는다.
- 파티클은 Compatibility에서 동작하는지 확인하고, 문제가 있으면 `CPUParticles2D`로 바꾼다.

- 프로젝트 설정: 기본 텍스처 필터 `Nearest`, stretch mode `canvas_items`(또는 `viewport`), integer scale 사용.
- 기본 해상도는 640x360 기준.
- 기본은 `Sprite2D` 한 장 + 코드 애니메이션이다. 프레임 애니메이션이 꼭 필요할 때만 `AnimatedSprite2D` + `SpriteFrames`를 쓴다.
- 강화 단계별 무기 표현은 새 스프라이트가 아니라 셰이더 파라미터, 파티클, `Line2D` 궤적으로 바꾼다.

## 애니메이션 원칙 (그림 최소화)

그림 프레임을 늘리는 대신 코드로 움직임을 만든다. 캐릭터와 적 하나당 그림 1~4장으로 동작하는 것을 목표로 한다.

- 그림과 이펙트도 먼저 Godot 안에서 만든다: `Polygon2D`, `Line2D`, `_draw()`, `GradientTexture2D`/`NoiseTexture2D`, 셰이더, `CPUParticles2D`. 외부 그림 파일은 이것으로 부족할 때만 추가하고, 추가 전에 나에게 묻는다.

### 노드 구조
- 캐릭터와 적은 겉모습을 `Visual`(Node2D) 아래에 둔다. 코드 애니메이션은 `Visual`에만 적용하고, 충돌체와 루트 노드는 건드리지 않는다.
- 무기는 몸과 분리된 별도 스프라이트로 `WeaponPivot`(Node2D) 아래에 둔다. `WeaponPivot`은 마우스(적은 타깃) 방향으로 회전한다.
- 그림이 없는 회색 박스 단계에서는 `Visual` 아래에 도형(Polygon2D/ColorRect)을 둔다. 나중에 그림으로 바꿀 때 `Visual` 아래만 교체한다.

### 동작별 표현 방법
| 동작 | 방법 | 그림 프레임 |
| --- | --- | --- |
| 공격 | `WeaponPivot` 회전 Tween + 베기 이펙트 회전 | 0장 |
| 걷기 | `Visual` 위아래 흔들기(bob) + squash & stretch | 0~2장 |
| 피격 | 하얀 번쩍임 셰이더 + 넉백 + 짧은 흔들림 | 0장 |
| 회피 | 회전 또는 납작해지기 Tween + 반투명 | 0장 |
| 사망 | 파티클 폭발 + 축소 후 풀로 반환 | 0장 |
| 대기 | 숨쉬기(아주 작은 scale 변화) | 0장 |

### 구현 규칙
- 움직임은 Tween과 셰이더를 우선한다. `AnimationPlayer`나 스프라이트 프레임 애니메이션은 코드로 표현할 수 없을 때만 쓴다.
- 흔들림 크기, 속도, 번쩍임 시간 같은 값은 `@export` 또는 Resource로 빼서 에디터에서 조정할 수 있게 한다.
- 같은 노드에 Tween을 겹쳐 실행하지 않는다. 새 동작을 시작하기 전에 이전 Tween을 `kill()`한다.
- 풀링 대상(적, 투사체, 이펙트)은 풀로 돌아갈 때 `Visual`의 position, rotation, scale, modulate, 셰이더 파라미터를 초기값으로 되돌린다.
- 공용 셰이더: `shaders/hit_flash.gdshader`(`flash_amount` 0~1), `shaders/palette_swap.gdshader`(원래 색 4개 → 대상 색 4개).

### 적 변형 (그림 하나로 여러 종류)
- 색 변형은 팔레트 스왑 셰이더로 만든다. 같은 그림에 다른 색을 주면 다른 적이 된다.
- 엘리트와 보스는 기존 적을 크게 키우고 색과 이펙트를 바꿔서 먼저 만든다. 새 그림은 그다음에 고려한다.
- 색, 크기, 셰이더 파라미터는 `EnemyData`에 넣는다(`tint`, `palette_colors`, `visual_scale`, `is_elite`).

## 성능

- 적은 동시에 수백 마리가 나올 수 있다. 적, 투사체(플레이어와 적 모두), 이펙트는 오브젝트 풀링을 쓴다.
  - 예외: 회색 박스에서 적 1종을 한두 마리로 시험할 때는 풀 없이 만들 수 있다. 여러 마리를 스폰하는 기능(웨이브 스포너)부터는 풀을 먼저 만든다. 풀 없이 만들 때도 초기화 함수(`reset()` 등)는 따로 두어 나중에 풀 반환 경로로 쓴다.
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
3. 화면에 보이는 것(씬 배치, 도형, 색, 셰이더)을 바꿨으면 실제 렌더러로 셰이더 컴파일과 스크린샷을 확인한다. 창이 잠깐 뜬다. 결과 `.claude/shots/shot.png`를 직접 열어 본다:
   ```bash
   .claude/shot.sh [res://씬.tscn]
   ```
4. 그래도 확인할 수 없는 것(손맛, 타이밍, 움직임)은 사람이 확인할 항목으로 요약에 따로 적는다.
5. 오류가 있으면 고친 뒤 다시 확인하고, 확인 결과를 요약에 적는다.

## 개발 환경

- Windows. 터미널은 PowerShell을 기본으로 쓴다. Claude Code는 PowerShell에서 켜도 셸 명령(Bash 도구, hook)을 Git Bash로 실행하므로 Git for Windows는 깔려 있어야 한다.
- 하네스 스크립트(`.claude/*.sh`)와 Stop hook(`sh .claude/stop-verify.sh`)은 POSIX sh 문법이다. Claude Code 안에서는 그대로 돌고, PowerShell에서 직접 돌릴 때는 `sh .claude/verify.sh`처럼 앞에 `sh`를 붙인다(Git의 `sh`가 PATH에 있어야 한다).
- 경로는 `res://` 기준으로 쓴다. 절대 경로를 코드에 넣지 않는다.
- Godot 4.7.x. `godot`은 Windows PATH에 등록한 `godot.exe`를 쓴다. 별칭(`.bashrc`)이나 `~/bin` 래퍼에 의존하지 않는다. 새 PC에서는:
  1. 콘솔 버전 실행 파일(`Godot_v4.7.2-stable_win64_console.exe`)을 `godot.exe`라는 이름으로 복사한다(예: `D:\tools\godot\godot.exe`).
  2. 그 폴더를 Windows 환경 변수 PATH에 추가한다.
  3. PowerShell과 Git Bash를 둘 다 새로 열고 `godot --version`이 나오는지 확인한다.

  콘솔 버전(`_console.exe`)을 써야 헤드리스 출력이 보인다. `godot`이 없으면 Stop hook은 검사를 건너뛰고 알린다.
- macOS(보조 PC): 앱 안 실행 파일을 PATH에 링크한다(`ln -s <Godot.app 경로>/Contents/MacOS/Godot /opt/homebrew/bin/godot`). 저장소의 `.sh`에는 실행 권한이 없어 Stop hook이 `Permission denied`로 실패하므로, 한 번 `git config core.fileMode false && chmod +x .claude/*.sh`를 한다(권한 변경이 diff에 안 잡힌다).
- Claude Code 플러그인: `mattpocock-skills@claude-plugins-official` (grill-me, grilling). 사용자 범위 설치라 PC마다 `claude plugin install`이 필요하다.

## 하지 말 것

- 온라인, 멀티플레이, 서버 기능을 추가하지 않는다.
- 기존 게임의 이름, 캐릭터, 세계관, 에셋을 쓰지 않는다. 모든 이름과 에셋은 오리지널이다.
- 라이선스를 확인하지 않은 에셋을 추가하지 않는다. 에셋을 추가하면 `assets/CREDITS.md`에 출처와 라이선스를 적는다.
