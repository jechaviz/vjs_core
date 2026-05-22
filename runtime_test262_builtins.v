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

fn test262_native_assert_member(name string) ?Value {
	methods := test262_native_assert_method_map()
	if method := methods[name] {
		return method
	}
	return none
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
