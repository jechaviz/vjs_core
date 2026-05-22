module veloscript_core

import math

fn test262_native_assert_object() Value {
	mut value := function_with_metadata(native_function_value('Test262.assert.assert', 0),
		'assert', 1)
	mut hidden := value.hidden.clone()
	for key, method in test262_native_assert_method_map() {
		hidden[key] = method
	}
	return value.with_hidden_static_methods(hidden)
}

fn test262_native_assert_method_map() map[string]Value {
	return {
		'isSameValue':  function_with_metadata(native_function_value('Test262.assert.isSameValue',
			0), 'isSameValue', 2)
		'sameValue':    function_with_metadata(native_function_value('Test262.assert.sameValue', 0),
			'sameValue', 2)
		'notSameValue': function_with_metadata(native_function_value('Test262.assert.notSameValue',
			0), 'notSameValue', 2)
	}
}

fn is_test262_assert_native(name string) bool {
	return name.starts_with('Test262.assert.')
}

fn (mut runtime Runtime) call_test262_assert_native(name string, args []Value) Value {
	method := name.all_after('Test262.assert.')
	return match method {
		'assert' {
			runtime.test262_assert_truthy(args)
		}
		'isSameValue' {
			left := if args.len > 0 { args[0] } else { undefined_value() }
			right := if args.len > 1 { args[1] } else { undefined_value() }
			bool_value(test262_same_value(left, right))
		}
		'sameValue' {
			runtime.test262_assert_same_value(args, true)
		}
		'notSameValue' {
			runtime.test262_assert_same_value(args, false)
		}
		else {
			runtime.throw_js_error('Test262Error', 'unsupported native assert ${method}')
		}
	}
}

fn (mut runtime Runtime) test262_assert_truthy(args []Value) Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .boolean && value.boolean {
		return undefined_value()
	}
	message := if args.len > 1 && args[1].kind != .undefined {
		args[1].display()
	} else {
		'Expected true but got ${value.display()}'
	}
	return runtime.throw_js_error('Test262Error', message)
}

fn (mut runtime Runtime) test262_assert_same_value(args []Value, expected bool) Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	if test262_same_value(left, right) == expected {
		return undefined_value()
	}
	message := if args.len > 2 && args[2].kind != .undefined { args[2].display() + ' ' } else { '' }
	suffix := if expected { 'to be true' } else { 'to be false' }
	return runtime.throw_js_error('Test262Error',
		'${message}Expected SameValue(${left.display()}, ${right.display()}) ${suffix}')
}

fn test262_same_value(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .number {
		if is_nan_number(left.number) || is_nan_number(right.number) {
			return is_nan_number(left.number) && is_nan_number(right.number)
		}
		if left.number == 0 && right.number == 0 {
			return test262_negative_zero(left.number) == test262_negative_zero(right.number)
		}
		return left.number == right.number
	}
	return strict_equal(left, right)
}

fn test262_negative_zero(value f64) bool {
	return value == 0 && 1.0 / value == math.inf(-1)
}

fn (mut runtime Runtime) call_test262_native_string_substr(args []Value) !Value {
	text := test262_string_arg(args, 0, 'string') or {
		return runtime.throw_js_error('Test262Error', err.msg())
	}
	start_value := test262_arg(args, 1)
	if start_value.kind != .number {
		return runtime.throw_js_error('Test262Error',
			'expected number start for native StringSubstr')
	}
	length_value := test262_arg(args, 2)
	if length_value.kind != .undefined && length_value.kind != .number {
		return runtime.throw_js_error('Test262Error',
			'expected number or undefined length for native StringSubstr')
	}
	size := string_utf16_len_fast(text)
	start := test262_substr_start_index(start_value.number, size)
	length := if length_value.kind == .undefined {
		size
	} else {
		test262_substr_length(length_value.number, size)
	}
	end := if start + length > size { size } else { start + length }
	return runtime.guarded_string_value(test262_substring_utf16(text, start, end),
		'Test262.nativeStringSubstr')
}

fn test262_arg(args []Value, index int) Value {
	if index >= args.len {
		return undefined_value()
	}
	return args[index]
}

fn test262_string_arg(args []Value, index int, name string) !string {
	value := test262_arg(args, index)
	if value.kind != .str {
		return error('expected string ${name} for native StringSubstr')
	}
	return value.text
}

fn test262_to_integer_or_infinity(number f64) f64 {
	if is_nan_number(number) {
		return 0.0
	}
	if number == 0 || !is_finite_number(number) {
		return number
	}
	return math.trunc(number)
}

fn test262_substr_start_index(number f64, size int) int {
	integer := test262_to_integer_or_infinity(number)
	if integer == math.inf(-1) {
		return 0
	}
	if integer < 0 {
		adjusted := f64(size) + integer
		if adjusted <= 0 {
			return 0
		}
		return int(adjusted)
	}
	if integer >= f64(size) {
		return size
	}
	return int(integer)
}

fn test262_substr_length(number f64, size int) int {
	integer := test262_to_integer_or_infinity(number)
	if integer <= 0 || integer == math.inf(-1) {
		return 0
	}
	if integer >= f64(size) || integer == math.inf(1) {
		return size
	}
	return int(integer)
}

fn test262_substring_utf16(text string, start int, end int) string {
	if end <= start {
		return ''
	}
	if is_ascii_text(text) {
		return text[start..end]
	}
	units := utf16_code_units(text)
	return string_from_utf16_units(units[start..end])
}
