class_name QuestIndicator
extends Label
# 책임: 전투 HUD의 의뢰 진행 한 줄. Events.quest_progressed로 받는다. 의뢰가 없으면 숨는다.

@export var color: Color = Color(0.8, 0.85, 1.0)
@export var done_color: Color = Color(0.55, 1.0, 0.6)
@export var punch_scale: float = 1.2
@export var punch_time: float = 0.15

var _tween: Tween


func _ready() -> void:
	add_theme_font_size_override("font_size", 9)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 2)
	pivot_offset = Vector2(0, 6)
	# 보스 체력 막대(x 200부터)에 닿기 전에 줄을 바꾼다.
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size.x = 184
	hide()
	Events.quest_progressed.connect(_on_quest_progressed)


func _on_quest_progressed(quest: QuestData, count: int, done: bool) -> void:
	visible = quest != null
	if quest == null:
		return
	text = tr("HUD_QUEST_DONE") if done else tr("HUD_QUEST") % [RunQuests.label_of(quest, RunManager.quests.from_stage), count, quest.target]
	add_theme_color_override("font_color", done_color if done else color)
	if count == 0:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	scale = Vector2.ONE * punch_scale
	_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "scale", Vector2.ONE, punch_time)
