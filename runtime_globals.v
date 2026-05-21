module veloscript_core

import math

const js_max_safe_integer = 9007199254740991.0

fn is_global_builtin(name string) bool {
	return name in ['Object', 'Array', 'Number', 'BigInt', 'String', 'Symbol', 'Boolean', 'Error',
		'RegExp', 'parseInt', 'parseFloat', 'isNaN', 'isFinite']
}

fn (mut runtime Runtime) call_global_builtin(name string, args []Expr) !Value {
	if name == 'Symbol' {
		return runtime.symbol_constructor_values(runtime.eval_argument_values(args)!)
	}
	return call_global_builtin_values(name, runtime.eval_argument_values(args)!)
}

fn call_global_builtin_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'Object' { object_constructor_value(value) }
		'Array' { array_constructor_values(values) }
		'Number' { number_value(to_number(value)) }
		'BigInt' { bigint_constructor_value(value)! }
		'String' { string_value(to_js_string(value)) }
		'Symbol' { symbol_value('detached:${value.display()}') }
		'Boolean' { bool_value(value.truthy()) }
		'Error' { error_object_value_from_values('Error', values) }
		'RegExp' { regexp_constructor_values(values)! }
		'parseInt' { number_value(parse_int_value(value.display(), parse_int_radix_arg(values))) }
		'parseFloat' { number_value(parse_float_value(value.display())) }
		'isNaN' { bool_value(is_nan_number(to_number(value))) }
		'isFinite' { bool_value(is_finite_number(to_number(value))) }
		else { error('unsupported global ${name}') }
	}
}

fn global_native_function(name string) Value {
	return native_function_value('Global.${name}', 0)
}

fn (mut runtime Runtime) call_number_static(name string, args []Expr) !Value {
	return call_number_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_number_static_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'isNaN' { bool_value(value.kind == .number && is_nan_number(value.number)) }
		'isFinite' { bool_value(value.kind == .number && is_finite_number(value.number)) }
		'isInteger' { bool_value(value.kind == .number && is_integer_number(value.number)) }
		'isSafeInteger' { bool_value(value.kind == .number && is_safe_integer_number(value.number)) }
		'parseInt' { number_value(parse_int_value(value.display(), parse_int_radix_arg(values))) }
		'parseFloat' { number_value(parse_float_value(value.display())) }
		else { error('unsupported Number.${name}') }
	}
}

fn (mut runtime Runtime) call_string_static(name string, args []Expr) !Value {
	return call_string_static_values(name, runtime.eval_argument_values(args)!)
}

fn call_string_static_values(name string, values []Value) !Value {
	match name {
		'fromCharCode' {
			mut bytes := []u8{cap: values.len}
			for value in values {
				bytes << u8(int(to_number(value)))
			}
			return string_value(bytes.bytestr())
		}
		'fromCodePoint' {
			return string_value(string_from_code_points(values)!)
		}
		'raw' {
			return string_raw_values(values)
		}
		else {
			return error('unsupported String.${name}')
		}
	}
}

fn to_number(value Value) f64 {
	return match value.kind {
		.undefined {
			math.nan()
		}
		.null {
			0.0
		}
		.boolean {
			if value.boolean {
				1.0
			} else {
				0.0
			}
		}
		.number {
			value.number
		}
		.bigint {
			value.text.f64()
		}
		.str {
			number_from_text(value.text)
		}
		else {
			math.nan()
		}
	}
}

fn to_js_string(value Value) string {
	return match value.kind {
		.undefined {
			'undefined'
		}
		.null {
			'null'
		}
		.boolean {
			if value.boolean {
				'true'
			} else {
				'false'
			}
		}
		.number {
			trim_number(value.number)
		}
		.bigint {
			value.text
		}
		.str {
			value.text
		}
		.symbol {
			value.display()
		}
		else {
			value.display()
		}
	}
}

fn number_from_text(text string) f64 {
	clean := text.trim_space()
	if clean == '' {
		return 0.0
	}
	if clean == 'Infinity' || clean == '+Infinity' {
		return math.inf(1)
	}
	if clean == '-Infinity' {
		return math.inf(-1)
	}
	if !is_full_number(clean) {
		return math.nan()
	}
	return clean.f64()
}

fn parse_int_value(text string, radix_value Value) f64 {
	clean := text.trim_space()
	if clean == '' {
		return math.nan()
	}
	mut index := 0
	mut sign := 1.0
	if clean[index] == `+` || clean[index] == `-` {
		if clean[index] == `-` {
			sign = -1.0
		}
		index++
	}
	mut radix := parse_int_radix(radix_value)
	infer_radix := radix == 0
	if !infer_radix && (radix < 2 || radix > 36) {
		return math.nan()
	}
	if index + 1 < clean.len && clean[index] == `0`
		&& (clean[index + 1] == `x` || clean[index + 1] == `X`) && (infer_radix || radix == 16) {
		index += 2
		if infer_radix {
			radix = 16
		}
	} else if infer_radix {
		radix = 10
	}
	start := index
	mut result := 0.0
	for index < clean.len {
		digit := parse_int_digit_value(clean[index])
		if digit < 0 || digit >= radix {
			break
		}
		result = result * f64(radix) + f64(digit)
		index++
	}
	if index == start {
		return math.nan()
	}
	return sign * result
}

fn parse_int_radix_arg(values []Value) Value {
	if values.len < 2 {
		return undefined_value()
	}
	return values[1]
}

fn parse_int_radix(value Value) int {
	if value.kind == .undefined {
		return 0
	}
	number := to_number(value)
	if is_nan_number(number) || !is_finite_number(number) || number == 0 {
		return 0
	}
	return int(math.trunc(number))
}

fn parse_int_digit_value(ch u8) int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `z` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `Z` {
		return int(ch - `A`) + 10
	}
	return -1
}

fn parse_float_value(text string) f64 {
	clean := text.trim_space()
	if clean == '' {
		return math.nan()
	}
	mut index := 0
	mut sign := 1.0
	if clean[index] == `+` || clean[index] == `-` {
		if clean[index] == `-` {
			sign = -1.0
		}
		index++
	}
	if clean[index..].starts_with('Infinity') {
		return sign * math.inf(1)
	}
	digit_start := index
	for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
		index++
	}
	if index < clean.len && clean[index] == `.` {
		index++
		for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
			index++
		}
	}
	if index == digit_start || (index == digit_start + 1 && clean[digit_start] == `.`) {
		return math.nan()
	}
	if index < clean.len && (clean[index] == `e` || clean[index] == `E`) {
		exp_start := index
		index++
		if index < clean.len && (clean[index] == `+` || clean[index] == `-`) {
			index++
		}
		exp_digits := index
		for index < clean.len && clean[index] >= `0` && clean[index] <= `9` {
			index++
		}
		if index == exp_digits {
			index = exp_start
		}
	}
	return clean[..index].f64()
}

fn is_full_number(text string) bool {
	mut index := 0
	if text[index] == `+` || text[index] == `-` {
		index++
	}
	digits_start := index
	for index < text.len && text[index] >= `0` && text[index] <= `9` {
		index++
	}
	if index < text.len && text[index] == `.` {
		index++
		for index < text.len && text[index] >= `0` && text[index] <= `9` {
			index++
		}
	}
	if index == digits_start || (index == digits_start + 1 && text[digits_start] == `.`) {
		return false
	}
	if index < text.len && (text[index] == `e` || text[index] == `E`) {
		index++
		if index < text.len && (text[index] == `+` || text[index] == `-`) {
			index++
		}
		exp_start := index
		for index < text.len && text[index] >= `0` && text[index] <= `9` {
			index++
		}
		if index == exp_start {
			return false
		}
	}
	return index == text.len
}

fn is_nan_number(value f64) bool {
	return value != value
}

fn is_finite_number(value f64) bool {
	return !is_nan_number(value) && value != math.inf(1) && value != math.inf(-1)
}

fn is_integer_number(value f64) bool {
	return is_finite_number(value) && value == math.trunc(value)
}

fn is_safe_integer_number(value f64) bool {
	return is_integer_number(value) && value >= -js_max_safe_integer && value <= js_max_safe_integer
}
