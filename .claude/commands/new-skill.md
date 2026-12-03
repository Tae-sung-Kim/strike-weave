---
description: SkillData .tres 하나를 추가한다 (근접/원거리)
---
스킬 추가 절차. 인자: $ARGUMENTS

1. 먼저 나에게 묻는다: 근접(MELEE)인가 원거리(RANGED)인가? id, 표시 이름, 대미지 배율, 범위, 효과도 함께 확인한다.
2. `resources/skill_data.gd`(SkillData)의 필드만 사용한다. 코드에 수치를 넣지 말고 `data/skills/<id>.tres`에 둔다.
3. 원거리면 `scenes/projectiles/<id>_projectile.tscn`도 만든다. 풀링 대상으로 설계하고(화면 밖/수명 종료 시 풀 반환), `projectile_speed`, `pierce_count`는 .tres에 둔다. 투사체도 근접과 같은 대미지 계산 함수를 거친다.
4. 공격 표현은 그림 프레임 없이 `WeaponPivot` 회전 Tween + 베기/발사 이펙트 회전으로 만든다(CLAUDE.md "애니메이션 원칙"). 근접과 원거리는 같은 모션을 쓰고 투사체와 이펙트만 바꾼다. 이전 Tween은 `kill()`한 뒤 새로 시작하고, 각도·시간 같은 값은 `@export`나 SkillData에 둔다. 이펙트 씬이 필요하면 `scenes/effects/`에 단순한 .tscn으로 만들고 로직은 스크립트에 둔다. 이펙트도 풀링 대상이므로 반환 시 transform, modulate, 셰이더 파라미터를 초기화한다.
5. `.claude/verify.sh`로 검증하고, 로직이 있으면 `.claude/test.sh`도 돌린다. `godot-reviewer`로 검토한 뒤 만든 파일 목록을 요약한다. 커밋은 하지 않는다.
