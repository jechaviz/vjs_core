module veloscript_core

import math

const js_uint32_modulus = 4294967296.0

fn bitwise_not_value(value Value) !Value {
	if value.kind == .bigint {
		return error('BigInt bitwise operators are not yet supported')
	}
	return number_value(f64(~to_int32_value(value)))
}

fn bitwise_binary_values(op string, left Value, right Value) !Value {
	if left.kind == .bigint || right.kind == .bigint {
		return error('BigInt bitwise operators are not yet supported')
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
