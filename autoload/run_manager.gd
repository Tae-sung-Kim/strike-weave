# 책임: 한 판의 흐름 결정(다음 웨이브, 선택 화면, 보스, 종료). Arena는 시그널로만 알리고 이 노드가 다음 단계를 정한다.
extends Node

## 플레이어가 쓰러진 뒤 다시 시작할 때까지 기다리는 시간(초).
@export var restart_delay: float = 1.0


func _ready() -> void:
	Events.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	Events.run_ended.emit(false)
	# shortcut: 결과 화면 없이 같은 씬을 다시 시작한다. 결과 화면이 생기면 그쪽으로 보낸다.
	await get_tree().create_timer(restart_delay).timeout
	get_tree().reload_current_scene()
