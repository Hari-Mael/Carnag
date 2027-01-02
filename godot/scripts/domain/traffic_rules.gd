class_name TrafficRules
extends RefCounted

const SAFE_GAP := 7.0
const REACTION_GAP := 28.0
const OVERTAKE_CLEAR := 110.0
const ABORT_CLEAR := 45.0
const CAR_WIDTH := 2.0


static func follow_speed(desired: float, gap: float, leader_speed: float) -> float:
	if gap >= REACTION_GAP:
		return desired
	var ratio := clampf((gap - SAFE_GAP) / (REACTION_GAP - SAFE_GAP), 0.0, 1.0)
	var floor_speed := clampf(leader_speed, 0.0, desired)
	if gap <= SAFE_GAP:
		return floor_speed * clampf(gap / SAFE_GAP, 0.0, 1.0)
	return lerpf(floor_speed, desired, ratio)


static func can_overtake(oncoming_gap: float) -> bool:
	return oncoming_gap >= OVERTAKE_CLEAR


static func must_abort(oncoming_gap: float) -> bool:
	return oncoming_gap < ABORT_CLEAR


static func collides(distance: float, lateral_gap: float, half_lengths: float) -> bool:
	return absf(distance) < half_lengths and absf(lateral_gap) < CAR_WIDTH
