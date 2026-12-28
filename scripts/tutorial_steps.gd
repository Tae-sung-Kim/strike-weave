class_name TutorialSteps
extends RefCounted
# 책임: 첫 판 안내의 단계 순서. 지금 단계에서 기다리는 행동을 하면 다음 단계로 넘어간다. 순수 함수(화면은 TutorialHint).

const MOVE: StringName = &"move"
const ATTACK: StringName = &"attack"
const SKILL: StringName = &"skill"
## 같은 적에게 이어 맞혀 콤보 보너스를 내기(장착한 스킬에 되는 순서가 없으면 건너뛴다).
const COMBO: StringName = &"combo"
const DODGE: StringName = &"dodge"
## 안내 순서. 이 행동을 차례로 하면 끝난다.
const ORDER: Array[StringName] = [MOVE, ATTACK, SKILL, COMBO, DODGE]


## 지금 단계(step)에서 action을 했을 때의 다음 단계. 기다리는 행동이 아니면 그대로. ORDER.size()면 끝.
static func advance(step: int, action: StringName) -> int:
	if step < ORDER.size() and ORDER[step] == action:
		return step + 1
	return step


static func is_done(step: int) -> bool:
	return step >= ORDER.size()
