class_name RoomZone
extends Resource
# 속성 지역 하나(불·물·번개). 방(웨이브)을 이 지역으로 고르면 그 방의 지형·바닥 색조가 정해진다. 문 선택 화면에 이름과 한 줄 힌트가 보인다.

## 지역 이름과 한 줄 힌트(번역 키).
@export var display_name: String = ""
@export var hint: String = ""
## 문 카드의 색 띠.
@export var color: Color = Color(1, 1, 1)
## 이 지역의 속성 지형 종류와 개수(기본 1~2개보다 많이).
@export var terrain: TerrainData
@export var terrain_count: int = 3
## 바닥에 곱하는 색조(흰색 = 변화 없음).
@export var tint: Color = Color(1, 1, 1)
