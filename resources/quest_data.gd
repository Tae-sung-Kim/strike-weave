class_name QuestData
extends Resource
# 의뢰 하나: 이번 판에서 kind에 맞는 일을 target번 하면 보상. 판정은 RunQuests, 낼 수 있는지는 QuestRules. 새 의뢰는 data/quests/quests.tres에 추가한다.

## REACTION = 속성 반응(reaction_id가 비면 아무 반응), GROUND = 바닥 반응, SLAM = 기둥·벽 박기, DODGE = 완벽 회피, COMBO = min_multiplier배 이상 콤보, CLEAN_STAGE = 맞지 않고 단계 깨기, BOSS_NO_BASIC = 그 단계에서 평타 없이 보스 잡기. 새 값은 맨 뒤에.
enum Kind { REACTION, GROUND, SLAM, DODGE, COMBO, CLEAN_STAGE, BOSS_NO_BASIC }
## CURRENCY = 재화(QuestList.currency_reward). 룬·조각은 어려운 의뢰만 준다.
enum Reward { RUNE, SHARD, CURRENCY }

@export var id: StringName
## 내용 번역 키. 목표 횟수를 %d로 받는다.
@export var text: String
@export var kind: Kind = Kind.REACTION
@export var target: int = 1
## REACTION: 이 반응만 센다(ReactionRule.display_name).
@export var reaction_id: String = ""
## COMBO: 이 배율 이상만 센다.
@export var min_multiplier: float = 1.5
@export var reward: Reward = Reward.RUNE


func label() -> String:
	return TranslationServer.translate(text) % target
