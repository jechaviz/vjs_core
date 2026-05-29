module veloscript_core

import math

fn to_int8_typed_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return 0
	}
	mut wrapped := math.fmod(math.trunc(value), 256.0)
	if wrapped == 0 {
		return 0
	}
	if wrapped < 0 {
		wrapped += 256
	}
	if wrapped >= 128 {
		wrapped -= 256
	}
	return f64(wrapped)
}

fn to_uint8_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return 0
	}
	mut wrapped := math.fmod(math.trunc(value), 256.0)
	if wrapped == 0 {
		return 0
	}
	if wrapped < 0 {
		wrapped += 256
	}
	return wrapped
}

fn to_uint8_clamped_number(value f64) f64 {
	if is_nan_number(value) || value <= 0 {
		return 0
	}
	if value >= 255 {
		return 255
	}
	floor := math.floor(value)
	if value < floor + 0.5 {
		return floor
	}
	if value > floor + 0.5 {
		return floor + 1
	}
	if int(floor) % 2 == 1 {
		return floor + 1
	}
	return floor
}

fn to_int16_typed_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return 0
	}
	mut wrapped := math.fmod(math.trunc(value), 65536.0)
	if wrapped == 0 {
		return 0
	}
	if wrapped < 0 {
		wrapped += 65536
	}
	if wrapped >= 32768 {
		wrapped -= 65536
	}
	return f64(wrapped)
}

fn to_uint16_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return 0
	}
	mut wrapped := math.fmod(math.trunc(value), 65536.0)
	if wrapped == 0 {
		return 0
	}
	if wrapped < 0 {
		wrapped += 65536
	}
	return wrapped
}
