class_name ComboTable
extends Resource
# 순서 콤보 규칙 표와 공통 설정. 밸런스는 이 .tres만 고친다.

@export var rules: Array[ComboRule] = []
## 앞 스킬이 맞은 뒤 이 시간(초) 안에 다음 스킬이 맞아야 콤보.
@export var chain_time: float = 3.0
## 최종 배율(순서 콤보 × 속성 상성)을 이 범위로 자른다.
@export var min_multiplier: float = 0.5
@export var max_multiplier: float = 3.0
## 속성 상성: from_tag = 공격 태그, to_tag = 적 속성. 같은 속성·무속성은 규칙이 없으니 1.0.
@export var affinity_rules: Array[ComboRule] = []
## 룬(속성)이 없는 스킬의 대미지 배율(룬 없이도 쓸 만하게). 속성이 있으면 1.0. 평타(태그 없음)에는 적용하지 않는다.
@export var no_rune_damage_scale: float = 1.15
## 속성 반응(적 상태 + 공격 속성 → 배율·상태 지우기·주변 퍼짐).
@export var reactions: Array[ReactionRule] = []
@export_group("Combo Boost")
## 스킬을 이어 쓴 횟수(연속 수)가 이 값 이상이면 모든 스킬이 강화된다(3 = 세 번째 스킬부터).
@export var boost_from_chain: int = 3
## 단계별 같은 스킬이 나가는 개수와 하나당 대미지 비율(1단계, 2단계 …). 모든 스킬에 똑같이 적용된다(막기·도약·돌진·내려찍기 제외). 개수가 늘수록 하나는 약해져 합계가 너무 세지 않게 한다.
@export var boost_counts: PackedInt32Array = PackedInt32Array([2, 3])
@export var boost_damage: PackedFloat32Array = PackedFloat32Array([0.9, 0.8])
## 강화 단계 수. 연속 수가 boost_from_chain이면 1단계, 하나 더 이어질 때마다 1단계씩 올라 이 값에서 멈춘다.
@export var boost_max_level: int = 2
## 순서가 맞아 보너스로 맞히면 나머지 스킬 쿨타임이 각자 전체 쿨타임의 이 비율만큼 줄어든다(방금 쓴 스킬은 빼서 하나만 반복하지 않게). 스킬 한 번에 한 번만(여러 적을 맞혀도). 0이면 꺼짐.
@export var bonus_cooldown_ratio: float = 0.0
## 쿨타임이 한 번 줄어든 뒤 다시 줄어들 수 있을 때까지(초). 콤보가 자주 터지는 구성에서 감소가 겹치지 않게 한다. 배율은 이 사이에도 받는다.
@export var bonus_cooldown_gap: float = 0.0
