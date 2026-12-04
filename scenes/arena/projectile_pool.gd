class_name ProjectilePool
extends NodePool
# 책임: 투사체 재사용(적·플레이어 공용). 꺼낸 투사체는 이 노드의 자식, 다 쓴(released) 투사체는 트리 밖에서 쉰다.


## scene의 투사체 하나를 꺼낸다. 쉬는 것이 없으면 새로 만든다. 쏘는 쪽이 launch()를 부른다.
func acquire(scene: PackedScene) -> Projectile:
	var projectile: Projectile = _take(scene) as Projectile
	add_child(projectile)
	projectile.reset()
	return projectile


func _parked(node: Node) -> void:
	node.reset()
