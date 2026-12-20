extends RefCounted

var sprint_seconds := 9.9
var maximum := 100.0
var current := maximum
var recovery_delay := 0.0
var exhausted := false

func step(delta: float, requested: bool, boosted: bool) -> bool:
	if boosted:
		return requested
	if requested and not exhausted:
		current = maxf(0,current-maximum*delta/sprint_seconds)
		recovery_delay = 0.0
		exhausted = current <= .00001
		return not exhausted
	recovery_delay = maxf(0,recovery_delay-delta)
	if recovery_delay <= 0:
		current = minf(maximum,current+maximum*delta/6.0999)
	if current >= maximum*.25:
		exhausted = false
	return false
