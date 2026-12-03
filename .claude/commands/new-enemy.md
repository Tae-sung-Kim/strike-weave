---
description: EnemyData .tres와 적 씬을 추가하고 풀링 대상으로 등록한다
---
적 추가 절차. 인자: $ARGUMENTS

1. 먼저 변형으로 되는지 확인한다. `data/enemies/`의 기존 적을 보고, 새 적을 "기존 씬 + `tint`/`palette_colors`/`visual_scale`/`is_elite` 변형"으로 만들 수 있는지 판단해 나에게 제안한다. 변형으로 되면 새 씬과 새 그림 없이 `.tres`만 추가한다(엘리트/보스도 먼저 이 방식으로).
2. 나에게 id, 표시 이름, max_hp, move_speed, contact_damage, 변형 값(tint, palette_colors, visual_scale, is_elite)을 확인한다.
3. `data/enemies/<id>.tres` (EnemyData)를 만든다. 수치와 색, 크기는 여기에만 둔다.
4. 변형으로 안 될 때만 `scenes/enemies/<id>.tscn`과 스크립트를 만들고 EnemyData의 `scene`에 연결한다. .tscn은 단순하게, 로직은 스크립트에. 겉모습은 `Visual`(Node2D) 아래에 두고(그림이 없으면 도형), 움직임은 CLAUDE.md "애니메이션 원칙"대로 Tween과 셰이더(`hit_flash`, `palette_swap`)로 만든다. 새 그림이 필요하면 장수(1~4장)와 이유를 나에게 먼저 말한다.
5. 적은 오브젝트 풀링 대상이다. 풀에서 꺼내고 반환하는 경로(사망 시 `Events.enemy_died` 시그널 후 풀 반환)를 따르게 하고, 반환 시 `Visual`의 position, rotation, scale, modulate, 셰이더 파라미터를 초기값으로 되돌린다. 풀이 아직 없으면 풀을 만들지 말고, CLAUDE.md "성능"의 예외(적 1종 한두 마리 시험)에 해당하는지 확인한다. 해당하면 풀 없이 만들되 `reset()`을 따로 두고, 아니면 나에게 먼저 알린다.
6. `.claude/verify.sh`로 검증하고, 로직이 있으면 `.claude/test.sh`도 돌린다. `godot-reviewer`로 검토한 뒤 만든 파일 목록을 요약한다. 커밋은 하지 않는다.
