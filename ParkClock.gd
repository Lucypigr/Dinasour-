extends RefCounted
## Small deterministic steps keep movement and transaction ordering stable at 3x.
const STEP := 1.0 / 30.0
var speed := 1
var suspended := false
var remainder := 0.0

func set_speed(value: int):
	speed = clampi(value, 0, 3)

func advance(real_delta: float, tick: Callable):
	if suspended or speed == 0:
		return
	remainder += clampf(real_delta, 0.0, 0.1) * speed
	while remainder + 0.00000001 >= STEP:
		remainder = maxf(0.0, remainder - STEP)
		tick.call(STEP)
