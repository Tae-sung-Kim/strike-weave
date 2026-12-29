class_name AccessoryRules
extends Resource
# 장신구 낱개(랜덤 수치) 규칙: 추가 옵션 목록, 옵션 개수, 보스 전리품 하한, 판매 값, 조합, 보관 칸. 수치는 data/accessories/rules.tres.

## 붙을 수 있는 추가 옵션들(같은 장신구에 같은 옵션은 두 번 붙지 않는다).
@export var affixes: Array[AccessoryAffix] = []
## 흡혈(life_steal): 장착 합계 상한, 적 한 마리당(보스는 따로) 회복 상한(최대 체력 비율).
## 회복 속도: 흡혈 1%마다 1초에 최대 체력의 life_steal_rate%까지 회복한다. life_steal_store초 치까지 모아 두었다 쓴다.
@export var life_steal_cap: float = 0.05
@export var life_steal_hit_cap: float = 0.01
@export var life_steal_boss_hit_cap: float = 0.03
@export var life_steal_rate: float = 0.2
@export var life_steal_store: float = 5.0
## 드랍으로 얻은 일반 장신구의 추가 옵션 개수 범위.
@export var drop_options_min: int = 0
@export var drop_options_max: int = 1
## 보스 전리품과 조합 결과의 추가 옵션 개수 범위.
@export var rare_options_min: int = 1
@export var rare_options_max: int = 2
## 보스 전리품은 수치를 이 비율 위에서만 뽑는다(0.4 = 범위의 위쪽 60%).
@export_range(0.0, 1.0) var trophy_roll_floor: float = 0.4
## 판매 값(재화). 보스 전리품은 trophy_sell_price.
@export var sell_price: int = 20
@export var trophy_sell_price: int = 150
## 같은 부위 몇 개를 넣어 하나를 만드는가, 조합 비용(재화).
@export var fuse_count: int = 3
@export var fuse_cost: int = 100
## 조합 결과의 기본 능력치 하한 = 재료들의 수치 위치(0~1) 평균 × 이 비율.
@export_range(0.0, 1.0) var fuse_roll_keep: float = 0.5
## 보관할 수 있는 최대 개수(넘치면 새로 얻은 것은 자동으로 팔린다).
@export var max_items: int = 99
