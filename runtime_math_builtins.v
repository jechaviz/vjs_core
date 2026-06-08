module veloscript_core

import math

fn (mut runtime Runtime) call_math(name string, args []Expr) !Value {
	if args_match_plain_arity(args, 1) && math_plain_unary_fast_name(name) {
		value := runtime.eval_expr(args[0])!
		match name {
			'abs' { return number_value(abs_number(to_number(value))) }
			'floor' { return number_value(math.floor(to_number(value))) }
			'ceil' { return number_value(math.ceil(to_number(value))) }
			'trunc' { return number_value(math.trunc(to_number(value))) }
			else {}
		}
	}
	if args_match_plain_arity(args, 2) && math_plain_binary_fast_name(name) {
		left := runtime.eval_expr(args[0])!
		right := runtime.eval_expr(args[1])!
		match name {
			'max' { return number_value(max_two_math_args(left, right)) }
			'min' { return number_value(min_two_math_args(left, right)) }
			'pow' { return number_value(math.pow(to_number(left), to_number(right))) }
			else {}
		}
	}
	values := runtime.eval_argument_values(args)!
	return runtime.call_math_values(name, values)
}

fn math_plain_unary_fast_name(name string) bool {
	return match name {
		'abs', 'floor', 'ceil', 'trunc' { true }
		else { false }
	}
}

fn math_plain_binary_fast_name(name string) bool {
	return match name {
		'max', 'min', 'pow' { true }
		else { false }
	}
}

fn (mut runtime Runtime) call_math_values(name string, values []Value) !Value {
	return match name {
		'abs' { number_value(abs_number(math_arg(values, 0))) }
		'acos' { number_value(math.acos(math_arg(values, 0))) }
		'acosh' { number_value(math.acosh(math_arg(values, 0))) }
		'asin' { number_value(math.asin(math_arg(values, 0))) }
		'asinh' { number_value(math.asinh(math_arg(values, 0))) }
		'atan' { number_value(math.atan(math_arg(values, 0))) }
		'atan2' { number_value(math.atan2(math_arg(values, 0), math_arg(values, 1))) }
		'atanh' { number_value(math.atanh(math_arg(values, 0))) }
		'max' { number_value(max_math_args(values)) }
		'min' { number_value(min_math_args(values)) }
		'floor' { number_value(math.floor(math_arg(values, 0))) }
		'f16round' { number_value(math_f16round_value(math_arg(values, 0))) }
		'ceil' { number_value(math.ceil(math_arg(values, 0))) }
		'trunc' { number_value(math.trunc(math_arg(values, 0))) }
		'cos' { number_value(math.cos(math_arg(values, 0))) }
		'cosh' { number_value(math.cosh(math_arg(values, 0))) }
		'exp' { number_value(math.exp(math_arg(values, 0))) }
		'expm1' { number_value(math_expm1_value(math_arg(values, 0))) }
		'fround' { number_value(math_fround_value(math_arg(values, 0))) }
		'log' { number_value(math.log(math_arg(values, 0))) }
		'log1p' { number_value(math.log1p(math_arg(values, 0))) }
		'log2' { number_value(math.log2(math_arg(values, 0))) }
		'log10' { number_value(math.log10(math_arg(values, 0))) }
		'round' { number_value(round_js_number(math_arg(values, 0))) }
		'sign' { number_value(sign_js_number(math_arg(values, 0))) }
		'sin' { number_value(math.sin(math_arg(values, 0))) }
		'sinh' { number_value(math.sinh(math_arg(values, 0))) }
		'sqrt' { number_value(math.sqrt(math_arg(values, 0))) }
		'tan' { number_value(math.tan(math_arg(values, 0))) }
		'tanh' { number_value(math.tanh(math_arg(values, 0))) }
		'pow' { number_value(math.pow(math_arg(values, 0), math_arg(values, 1))) }
		'cbrt' { number_value(math.cbrt(math_arg(values, 0))) }
		'clz32' { number_value(math_clz32(values)) }
		'hypot' { number_value(runtime.math_hypot_values(values)!) }
		'imul' { number_value(math_imul_values(values)) }
		'sumPrecise' { runtime.math_sum_precise_values(values) }
		else { error('unsupported Math.${name}') }
	}
}

fn abs_number(value f64) f64 {
	if value == 0 {
		return 0.0
	}
	if value < 0 {
		return -value
	}
	return value
}

fn math_arg(values []Value, index int) f64 {
	if index >= values.len {
		return math.nan()
	}
	return to_number(values[index])
}

fn max_math_args(values []Value) f64 {
	if values.len == 0 {
		return math.inf(-1)
	}
	mut result := math_arg(values, 0)
	if is_nan_number(result) {
		return math.nan()
	}
	for index in 1 .. values.len {
		value := math_arg(values, index)
		if is_nan_number(value) {
			return math.nan()
		}
		if value > result
			|| (value == 0 && result == 0 && is_negative_zero_number(result)
			&& !is_negative_zero_number(value)) {
			result = value
		}
	}
	return result
}

fn max_two_math_args(left Value, right Value) f64 {
	left_number := to_number(left)
	right_number := to_number(right)
	if is_nan_number(left_number) || is_nan_number(right_number) {
		return math.nan()
	}
	if right_number > left_number
		|| (right_number == 0 && left_number == 0 && is_negative_zero_number(left_number)
		&& !is_negative_zero_number(right_number)) {
		return right_number
	}
	return left_number
}

fn min_math_args(values []Value) f64 {
	if values.len == 0 {
		return math.inf(1)
	}
	mut result := math_arg(values, 0)
	if is_nan_number(result) {
		return math.nan()
	}
	for index in 1 .. values.len {
		value := math_arg(values, index)
		if is_nan_number(value) {
			return math.nan()
		}
		if value < result
			|| (value == 0 && result == 0 && !is_negative_zero_number(result)
			&& is_negative_zero_number(value)) {
			result = value
		}
	}
	return result
}

fn min_two_math_args(left Value, right Value) f64 {
	left_number := to_number(left)
	right_number := to_number(right)
	if is_nan_number(left_number) || is_nan_number(right_number) {
		return math.nan()
	}
	if right_number < left_number
		|| (right_number == 0 && left_number == 0 && !is_negative_zero_number(left_number)
		&& is_negative_zero_number(right_number)) {
		return right_number
	}
	return left_number
}

fn round_js_number(value f64) f64 {
	if !is_finite_number(value) || value == 0 {
		return value
	}
	return math.floor(value + 0.5)
}

fn sign_js_number(value f64) f64 {
	if is_nan_number(value) || value == 0 {
		return value
	}
	if value < 0 {
		return -1.0
	}
	return 1.0
}

fn math_expm1_value(value f64) f64 {
	if is_nan_number(value) || value == 0 {
		return value
	}
	if value == math.inf(-1) {
		return -1.0
	}
	if value == math.inf(1) {
		return math.inf(1)
	}
	return math.expm1(value)
}

fn math_fround_value(value f64) f64 {
	return f64(f32(value))
}

fn is_negative_zero_number(value f64) bool {
	return value == 0 && math.f64_bits(value) == u64(0x8000000000000000)
}

fn math_clz32(values []Value) f64 {
	value := if values.len > 0 { to_uint32_value(values[0]) } else { u32(0) }
	return f64(clz32_u32(value))
}

fn clz32_u32(value u32) int {
	if value == 0 {
		return 32
	}
	mut count := 0
	mut shifted := value
	if (shifted & u32(0xffff0000)) == 0 {
		count += 16
		shifted <<= 16
	}
	if (shifted & u32(0xff000000)) == 0 {
		count += 8
		shifted <<= 8
	}
	if (shifted & u32(0xf0000000)) == 0 {
		count += 4
		shifted <<= 4
	}
	if (shifted & u32(0xc0000000)) == 0 {
		count += 2
		shifted <<= 2
	}
	if (shifted & u32(0x80000000)) == 0 {
		count++
	}
	return count
}

fn (mut runtime Runtime) math_hypot_values(values []Value) !f64 {
	if values.len == 0 {
		return 0.0
	}
	mut numbers := []f64{cap: values.len}
	for value in values {
		numbers << runtime.to_number_value(value)!
		if runtime.throwing {
			return 0.0
		}
	}
	return math_hypot_numbers(numbers)
}

fn math_hypot_numbers(numbers []f64) f64 {
	mut max_abs := 0.0
	mut scaled_sum := 0.0
	mut has_nan := false
	for number in numbers {
		if number == math.inf(1) || number == math.inf(-1) {
			return math.inf(1)
		}
		if is_nan_number(number) {
			has_nan = true
			continue
		}
		absolute := abs_number(number)
		if absolute == 0 {
			continue
		}
		if absolute > max_abs {
			ratio := max_abs / absolute
			scaled_sum = scaled_sum * ratio * ratio + 1.0
			max_abs = absolute
		} else {
			ratio := absolute / max_abs
			scaled_sum += ratio * ratio
		}
	}
	if has_nan {
		return math.nan()
	}
	if max_abs == 0 {
		return 0.0
	}
	return max_abs * math.sqrt(scaled_sum)
}

fn math_imul_values(values []Value) f64 {
	left := if values.len > 0 { to_uint32_value(values[0]) } else { u32(0) }
	right := if values.len > 1 { to_uint32_value(values[1]) } else { u32(0) }
	product := u32((u64(left) * u64(right)) & u64(0xffffffff))
	return f64(i32(product))
}
