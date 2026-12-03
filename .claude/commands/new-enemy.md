---
description: EnemyData .tres와 적 씬을 추가하고 풀링 대상으로 등록한다
---
적 추가 절차. 인자: $ARGUMENTS

1. 먼저 나에게 id, 표시 이름, max_hp, move_speed, contact_damage를 확인한다.
2. `data/enemies/<id>.tres` (EnemyData)를 만든다. 수치는 여기에만 둔다.
3. `scenes/enemies/<id>.tscn`과 스크립트를 만들고 EnemyData의 `scene`에 연결한다. .tscn은 단순하게, 로직은 스크립트에.
4. 적은 오브젝트 풀링 대상이다. 풀에서 꺼내고 반환하는 경로(사망 시 `Events.enemy_died` 시그널 후 풀 반환)를 따르게 한다. 풀 자체가 아직 없으면 만들지 말고 나에게 먼저 알린다.
5. `.claude/verify.sh`로 검증하고, 로직이 있으면 `.claude/test.sh`도 돌린다. `godot-reviewer`로 검토한 뒤 만든 파일 목록을 요약한다. 커밋은 하지 않는다.
