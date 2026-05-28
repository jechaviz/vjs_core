module veloscript_core

import math

const js_uint32_modulus = 4294967296.0

fn bitwise_not_value(value Value) !Value {
	if value.kind == .bigint {
		return bigint_value((~to_bigint_i64(value)!).str())
	}
	return number_value(f64(~to_int32_value(value)))
}

fn bitwise_binary_values(op string, left Value, right Value) !Value {
	if left.kind == .bigint || right.kind == .bigint {
		return bigint_bitwise_binary_values(op, left, right)!
	}
	left_i := to_int32_value(left)
	right_i := to_int32_value(right)
	count := shift_count(right)
	return match op {
		'&' { number_value(f64(left_i & right_i)) }
		'|' { number_value(f64(left_i | right_i)) }
		'^' { number_value(f64(left_i ^ right_i)) }
		'<<' { number_value(f64(i32(to_uint32_value(left) << count))) }
		'>>' { number_value(f64(i32(int(left_i) >> count))) }
		'>>>' { number_value(f64(to_uint32_value(left) >> count)) }
		else { error('unsupported bitwise operator ${op}') }
	}
}

fn (mut runtime Runtime) bitwise_not_runtime_value(value Value) !Value {
	if value.kind == .bigint {
		return bigint_value((~to_bigint_i64(value)!).str())
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(f64(~to_int32_value(number_value(number))))
}

fn (mut runtime Runtime) bitwise_binary_runtime_values(op string, left Value, right Value) !Value {
	if left.kind == .bigint || right.kind == .bigint {
		return bigint_bitwise_binary_values(op, left, right)!
	}
	left_number := runtime.to_number_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	right_number := runtime.to_number_value(right)!
	if runtime.throwing {
		return undefined_value()
	}
	left_value := number_value(left_number)
	right_value := number_value(right_number)
	left_i := to_int32_value(left_value)
	right_i := to_int32_value(right_value)
	count := shift_count(right_value)
	return match op {
		'&' { number_value(f64(left_i & right_i)) }
		'|' { number_value(f64(left_i | right_i)) }
		'^' { number_value(f64(left_i ^ right_i)) }
		'<<' { number_value(f64(i32(to_uint32_value(left_value) << count))) }
		'>>' { number_value(f64(i32(int(left_i) >> count))) }
		'>>>' { number_value(f64(to_uint32_value(left_value) >> count)) }
		else { error('unsupported bitwise operator ${op}') }
	}
}

fn bigint_bitwise_binary_values(op string, left Value, right Value) !Value {
	if left.kind != .bigint || right.kind != .bigint {
		return error('cannot mix BigInt with non-BigInt')
	}
	if op == '>>>' {
		return error('BigInt does not support unsigned right shift')
	}
	left_i := to_bigint_i64(left)!
	right_i := to_bigint_i64(right)!
	return match op {
		'&' { bigint_value((left_i & right_i).str()) }
		'|' { bigint_value((left_i | right_i).str()) }
		'^' { bigint_value((left_i ^ right_i).str()) }
		'<<' { bigint_value(bigint_shift_left(left_i, right_i).str()) }
		'>>' { bigint_value(bigint_shift_right(left_i, right_i).str()) }
		else { error('unsupported BigInt bitwise operator ${op}') }
	}
}

fn bigint_shift_left(value i64, count i64) i64 {
	if count < 0 {
		return bigint_shift_right(value, -count)
	}
	if count >= 63 {
		return 0
	}
	return value * i64(u64(1) << int(count))
}

fn bigint_shift_right(value i64, count i64) i64 {
	if count < 0 {
		return bigint_shift_left(value, -count)
	}
	if count >= 63 {
		return if value < 0 { i64(-1) } else { i64(0) }
	}
	return value >> int(count)
}

fn to_int32_value(value Value) i32 {
	return i32(to_uint32_value(value))
}

fn to_uint32_value(value Value) u32 {
	number := to_number(value)
	if !is_finite_number(number) || number == 0 {
		return u32(0)
	}
	mut wrapped := math.fmod(math.trunc(number), js_uint32_modulus)
	if wrapped < 0 {
		wrapped += js_uint32_modulus
	}
	return u32(wrapped)
}

fn shift_count(value Value) u32 {
	return to_uint32_value(value) & u32(31)
}
