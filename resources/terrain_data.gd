class_name TerrainData
extends Resource
# 속성 지형 한 종류(불·물·번개 바닥). 밟으면 해로운 효과를 받고, enemy_status가 있으면 밟은 적이 그 상태에 걸려 콤보·반응의 첫 타가 된다.

## 지형 속성 이름표(ElementData.tag와 같다: fire, water, lightning).
@export var tag: StringName
## 바닥에 칠하는 색(반투명).
@export var color: Color = Color(1, 1, 1, 0.2)
# 형을 StatusEffect로 두면 적 데이터의 순환 참조와 물려 종료 때 리소스 누수 오류가 난다.
## 밟은 적에게 거는 상태(StatusEffect. 불 = 화상, 비우면 없음). 같은 적에게는 status_interval초마다 한 번. 보스와 같은 속성 적은 제외.
@export var enemy_status: Resource
@export var status_interval: float = 3.0
## true면 바닥에 불빛을 비춘다(그림만).
@export var glows: bool = false
## 이 지형에 속성 스킬이 닿으면 일어나는 바닥 반응들(GroundReaction).
@export var reactions: Array[Resource] = []
## 밀린 적이 덜 멈추고 미끄러지는 정도(빙판, 0 = 없음, 0.8 = 감속이 80% 줄어듦). 보스와 같은 속성 적은 제외.
@export_range(0.0, 0.95) var slide: float = 0.0
## 이 지형 안에 서 있으면 입는 화상: 최대 체력 비율(0 = 없음)을 burn_interval초마다 입는다(플레이어·적 모두, 같은 속성 적과 보스는 제외).
@export_range(0.0, 0.2) var burn_percent: float = 0.0
@export var burn_interval: float = 1.0
## 독 지형: 안에 서 있는 동안 poison_interval초마다 독이 한 겹씩 쌓여(최대 poison_max_stacks) 그 겹 수 × poison_percent(최대 체력 비율)만큼 입는다. 벗어나면 겹이 사라진다(플레이어·적 모두, 같은 속성 적과 보스는 제외).
@export_range(0.0, 0.1) var poison_percent: float = 0.0
@export var poison_interval: float = 1.0
@export var poison_max_stacks: int = 3
## 이 지형 안에서 이동이 느려지는 정도(0.3 = 30% 느림, 0 = 없음). 같은 속성 적과 보스는 제외.
@export_range(0.0, 0.9) var slow: float = 0.0
## 이 지형 안에 서 있으면 shock_interval초마다 shock_time초 동안 감전(경직)한다(0 = 없음). 같은 속성 적과 보스는 제외.
@export var shock_interval: float = 0.0
@export var shock_time: float = 0.3
## 이 지형에 서 있으면 받는 대미지가 이 비율만큼 늘어난다(땅의 균열, 0 = 없음). 같은 속성 적과 보스는 제외.
@export_range(0.0, 1.0) var vulnerable: float = 0.0
## 이 지형 중심에서 바깥으로 밀어내는 속도(px/s, 바람. 0 = 없음). 같은 속성 적과 보스는 제외, 플레이어는 회피 중에는 안 밀린다.
@export_range(0.0, 200.0) var push: float = 0.0
