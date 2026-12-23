class_name AchievementData
extends Resource
# 책임: 업적 하나. 기록 값(stat)이 목표(target)에 닿으면 달성. 값 계산은 AchievementRules, 기록·알림은 Achievements(autoload).
# 목록은 data/achievements/achievements.tres(AchievementList). 새 업적은 .tres에 한 줄 추가한다.

## 뱃지 모양(분류). 새 값은 맨 뒤에 붙인다.
enum Category { PROGRESS, RECORD, COMBO, COLLECT, SECRET, BATTLE }

@export var id: StringName
## 이름·설명 번역 키. 설명은 목표 값을 %s로 받을 수 있다.
@export var display_name: String
@export var description: String
@export var category: Category = Category.PROGRESS
## 기록 이름(AchievementRules의 STAT_*).
@export var stat: StringName
## 목표 값. 0 이하면 "전부"(반응 수·무기 수 등 데이터 개수, AchievementRules가 채운다).
@export var target: float = 1.0
## true면 낮을수록 좋다(클리어 시간). 기록이 없으면(0) 미달성.
@export var lower_is_better: bool = false
## 보스 러시 시간 업적: 이 각성 이상에서 낸 기록만 센다(0 = 아무 각성). 기본 난이도로 빨리 깨는 것과 구분한다.
@export var min_tier: int = 0
## true면 달성 전에는 이름·설명을 숨긴다.
@export var hidden: bool = false
## 처음 달성할 때 한 번 주는 재화(0 = 없음).
@export var reward_currency: int = 0
