class_name EffectPool
extends NodePool
# 책임: 한 번 터지는 이펙트(BurstEffect) 재사용. 꺼낸 이펙트는 이 노드의 자식, 끝난 이펙트는 트리 밖에서 쉰다.


## scene의 이펙트를 count개 꺼내 바로 터뜨린다(겹쳐 터뜨리면 더 많아 보인다). density = 이펙트 하나의 파티클 개수 배율.
func play(scene: PackedScene, at: Vector2, direction: Vector2, tint: Color, size: float = 1.0, count: int = 1, density: float = 1.0) -> void:
	for i in count:
		var effect: BurstEffect = _take(scene) as BurstEffect
		add_child(effect)
		effect.play(at, direction, tint, size, density)


func _parked(node: Node) -> void:
	node.reset()
