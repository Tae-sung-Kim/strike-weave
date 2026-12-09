class_name ActionCancel
extends RefCounted
# 순수 함수: 모션 중 다음 행동으로 넘어갈 수 있나. 모션이 cancel_point(0~1) 비율만큼 지나면 가능, 1이면 끝까지 기다린다.


static func can_act(motion_left: float, motion_total: float, cancel_point: float) -> bool:
	if motion_left <= 0.0:
		return true
	return motion_total > 0.0 and cancel_point < 1.0 and motion_left <= motion_total * (1.0 - cancel_point)
