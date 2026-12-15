class_name TerrainData
extends Resource
# 속성 지형 한 종류(불·물·번개 바닥). 그 위에서 공격하는 쪽의 같은 속성 공격은 세지고 반대 속성 공격은 약해진다(플레이어·적 모두).

## 지형 속성 이름표(ElementData.tag와 같다: fire, water, lightning).
@export var tag: StringName
## 이 지형에서 약해지는 반대 속성 이름표(비우면 없음).
@export var opposite: StringName
## 같은 속성 공격 배율, 반대 속성 공격 배율.
@export var boost: float = 1.3
@export var penalty: float = 0.7
## 바닥에 칠하는 색(반투명).
@export var color: Color = Color(1, 1, 1, 0.2)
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
