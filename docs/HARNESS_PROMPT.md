# Claude Code 하네스 요청 프롬프트

> **완료됨, 참고용.** 하네스 구축은 끝났고 이후 바뀐 점이 있다: 검증은 `godot --headless --quit` 대신 `.claude/verify.sh`(+ `.claude/test.sh`), Claude의 `git commit`/`git push`는 금지(사람이 직접), 기능 작업은 `/feature`로 한다. 현재 규칙은 `CLAUDE.md`가 기준이다.

사용 순서:
1. Godot 에디터에서 프로젝트 생성 (렌더러 Compatibility, 버전 관리 Git) 후 화면/입력/충돌 레이어 설정을 끝낸다.
2. 프로젝트 루트에 `CLAUDE.md`를 넣는다.
3. 기획 문서를 Markdown으로 내보내 `docs/GDD.md`로 저장한다.
4. Claude Code를 켜고 Plan 모드(Shift+Tab)에서 아래 프롬프트를 붙여 넣는다.
5. 계획을 확인하고 승인한다.

---

```
CLAUDE.md와 docs/GDD.md를 읽고, 이 Godot 4 프로젝트의 개발 하네스를 만들어줘.
게임은 Strikeweave(가제), 2D 탑다운 액션 로그라이트야.
이번 작업은 하네스와 빈 뼈대만 만든다. 플레이어 이동, 전투, UI 같은 게임 기능은 절대 만들지 마.

## 만들 것

1. 폴더 구조
   - CLAUDE.md의 폴더 구조대로 생성 (빈 폴더에는 .gitkeep)

2. autoload 껍데기
   - autoload/events.gd, run_manager.gd, save_manager.gd
   - 정적 타입, 파일 맨 위 주석에 책임만 적기. 로직은 넣지 않는다.
   - events.gd에는 앞으로 쓸 시그널 이름만 선언 (enemy_died, wave_cleared, run_ended, combo_step_triggered 정도)
   - project.godot의 [autoload]에 Events, RunManager, SaveManager로 등록

3. Resource 클래스 정의 (resources/)
   - SkillData: id, display_name, icon, range_type(enum MELEE/RANGED), damage_multiplier, area, effects, effect_scene,
     원거리 전용 필드(projectile_scene, projectile_speed, pierce_count)
   - WeaponData: id, display_name, weapon_type(enum, 지금은 기본값 하나), base_damage, upgrade_level
   - EnemyData: id, display_name, max_hp, move_speed, contact_damage, scene
   - WaveData: enemies(스폰 목록), duration, is_boss_wave
   - 모두 class_name + @export, 정적 타입. 값이 들어간 .tres는 만들지 않는다.

4. .claude/settings.json
   - 허용: godot --headless 실행, git status/diff/log/add/commit
   - 금지: rm -rf, git push, .godot/ 폴더 수정

5. .claude/commands/
   - verify.md: godot --headless --quit 실행 → 오류 정리 → 원인과 수정 방법 제안
   - new-skill.md: SkillData .tres 하나 추가하는 절차. 근접/원거리를 먼저 묻고, 원거리면 투사체 씬도 만든다.
   - new-enemy.md: EnemyData .tres + 적 씬 추가 절차 (풀링 대상으로 등록하는 것까지)
   - log.md: 이번 세션에서 한 일을 docs/progress.md에 추가

6. Hook
   - 작업이 끝날 때(Stop) godot --headless --quit을 실행해서 오류가 있으면 알려주기
   - 실행 파일은 PATH나 별칭의 godot을 쓴다. 경로를 하드코딩하지 않는다.

7. 문서 템플릿
   - docs/progress.md: 날짜 / 한 일 / 다음 할 일 / 막힌 점 형식
   - assets/CREDITS.md: 에셋 이름 / 작가 / 출처 URL / 라이선스 / 상업 이용 가능 여부 표

## 진행 방식
- 먼저 계획(만들 파일 목록과 각 파일 내용 요약)을 보여주고 내 승인을 받은 뒤 진행해.
- project.godot은 [autoload] 섹션만 수정한다. 화면, 입력, 렌더링 설정은 건드리지 마.
- 끝나면 godot --headless --quit로 검증하고, 결과와 만든 파일 목록을 요약해줘.
- 마지막으로 docs/progress.md에 오늘 작업을 첫 기록으로 남겨줘.
```

---

## 하네스가 끝난 뒤 첫 실전 작업 (예시)

하네스 규칙이 잘 지켜지는지 확인하는 용도로, 작은 기능 하나만 시킨다.

```
회색 박스 1단계: 플레이어 이동과 마우스 조준만 만들어줘.
- 플레이어는 CharacterBody2D + 사각형 도형 (아트 없음)
- Input Map의 move_* 액션으로 이동
- 마우스 방향을 가리키는 조준선 표시
- 아레나는 벽으로 둘러싼 빈 방 하나
공격, 적, UI는 아직 만들지 마. 끝나면 /verify로 확인해줘.
```
