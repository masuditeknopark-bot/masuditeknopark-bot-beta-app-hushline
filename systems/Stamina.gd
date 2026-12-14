extends RefCounted

const MAXIMUM := 100.0
var current := MAXIMUM
var recovery_delay := 0.0
var exhausted := false

func step(delta: float, requested: bool, boosted: bool) -> bool:
	if boosted:
		return requested
	if requested and not exhausted:
		current = maxf(0,current-24.0*delta)
		recovery_delay = .8
		exhausted = current <= .00001
		return not exhausted
	recovery_delay = maxf(0,recovery_delay-delta)
	if recovery_delay <= 0:
		current = minf(MAXIMUM,current+18.0*delta)
	if current >= 25.0:
		exhausted = false
	return false
