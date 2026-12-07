class_name StatusEffect
extends Resource
# 상태 효과 하나(스킬이 맞힐 때 건다). 수치는 .tres에서만 고친다. 다시 걸리면 시간만 처음으로(겹치지 않음).

## BLEED·BURN = 주기마다 대미지(표시만 다름), CHILL = 이동·공격 느려짐, SHOCK = 경직(이동·공격이 멈춤), AIRBORNE = 공중에 뜸(경직 + 몸이 떴다 떨어짐), CRACK = 균열(표시 태그만, 콤보 규칙이 받는 대미지를 올린다). 새 값은 맨 뒤에 붙인다(.tres는 숫자로 저장).
enum Kind { BLEED, CHILL, BURN, SHOCK, AIRBORNE, CRACK }

@export var kind: Kind = Kind.BLEED
@export var duration: float = 3.0
## 걸린 동안 붙는 상황 태그(콤보 규칙 앞 태그).
@export var tag: StringName = &""

@export_group("Bleed / Burn")
@export var tick_interval: float = 0.5
## 한 번 대미지 = 걸 때 맞힌 대미지 × 이 비율(최소 1).
@export var tick_ratio: float = 0.2

@export_group("Chill")
## 느려지는 정도(0.4 = 40% 느림).
@export_range(0.0, 0.95) var slow: float = 0.4
