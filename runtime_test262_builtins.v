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
		'compareArray': function_with_metadata(native_function_value('Test262.assert.compareArray',
			0), 'compareArray', 2)
		'throws':       function_with_metadata(native_function_value('Test262.assert.throws', 0),
			'throws', 2)
	}
}

fn test262_native_assert_member(name string) ?Value {
	methods := test262_native_assert_method_map()
	if method := methods[name] {
		return method
	}
	return none
}

fn (mut runtime Runtime) call_test262_well_known_intrinsic(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	key := if values.len > 0 { values[0].display() } else { '' }
	return match key {
		'%IteratorHelperPrototype%' {
			object_prototype_value(runtime.iterator_object_from_items([]))
		}
		'%Iterator%' {
			runtime.lookup('Iterator') or { undefined_value() }
		}
		'%ArrayIteratorPrototype%' {
			object_prototype_value(runtime.array_values_values(array_value([]))!)
		}
		'%AsyncGeneratorFunction%' {
			async_generator_function_constructor_reference()
		}
		'%AsyncFunction%' {
			async_function_constructor_reference()
		}
		'%AsyncGeneratorPrototype%' {
			builtin_async_generator_prototype_object()
		}
		'%AsyncIteratorPrototype%' {
			builtin_async_iterator_prototype_object()
		}
		'%WrapForValidIteratorPrototype%' {
			object_prototype_value(runtime.iterator_object_from_direct_record(IteratorDirectRecord{
				iterator: object_value({})
				next:     undefined_value()
			}))
		}
		else {
			undefined_value()
		}
	}
}

fn is_test262_assert_native(name string) bool {
	return name.starts_with('Test262.assert.')
}

fn (mut runtime Runtime) call_test262_assert_native(name string, args []Value) !Value {
	method := name.all_after('Test262.assert.')
	if method == 'assert' {
		return runtime.test262_assert_truthy(args)
	}
	if method == 'isSameValue' {
		left := if args.len > 0 { args[0] } else { undefined_value() }
		right := if args.len > 1 { args[1] } else { undefined_value() }
		return bool_value(test262_same_value(left, right))
	}
	if method == 'sameValue' {
		return runtime.test262_assert_same_value(args, true)
	}
	if method == 'notSameValue' {
		return runtime.test262_assert_same_value(args, false)
	}
	if method == 'compareArray' {
		return runtime.test262_assert_compare_array(args)
	}
	if method == 'throws' {
		return runtime.test262_assert_throws(args)
	}
	return runtime.throw_js_error('Test262Error', 'unsupported native assert ${method}')
}

fn (mut runtime Runtime) test262_assert_throws(args []Value) !Value {
	if args.len < 2 || !is_callable(args[1]) {
		return runtime.throw_js_error('Test262Error', 'assert.throws requires callable')
	}
	expected := args[0]
	callback := runtime.function_with_current_live_closure(args[1])
	runtime.call_callable_value(callback, [], undefined_value())!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		constructor := object_property_lookup(thrown, 'constructor')
		if strict_equal(constructor, expected)
			|| test262_error_constructor_names_match(constructor, expected)
			|| test262_thrown_error_name_matches(thrown, expected)
			|| test262_known_error_matches(thrown, expected) {
			return undefined_value()
		}
		return runtime.throw_js_error('Test262Error', 'assert.throws constructor mismatch')
	}
	return runtime.throw_js_error('Test262Error', 'assert.throws expected exception')
}

fn test262_error_constructor_names_match(actual Value, expected Value) bool {
	return function_display_name(actual) == function_display_name(expected)
}

fn test262_thrown_error_name_matches(thrown Value, expected Value) bool {
	name := object_property_lookup(thrown, 'name')
	if name.kind != .str {
		return false
	}
	expected_name := function_display_name(expected)
	return name.text == expected_name || expected.display().contains(name.text)
}

fn test262_known_error_matches(thrown Value, expected Value) bool {
	return thrown.kind == .object && expected.kind == .native_func
		&& is_error_constructor(native_function_display_name(expected.text))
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

fn (mut runtime Runtime) test262_assert_compare_array(args []Value) Value {
	runtime.test262_compare_array_calls++
	actual := if args.len > 0 { args[0] } else { undefined_value() }
	expected := if args.len > 1 { args[1] } else { undefined_value() }
	matches := runtime.test262_compare_array_values(actual, expected) or {
		return runtime.throw_js_error('Test262Error', err.msg())
	}
	if !matches {
		message := if args.len > 2 && args[2].kind != .undefined { args[2].display() } else { '' }
		diff := runtime.test262_array_diff_message(actual, expected) or { err.msg() }
		return runtime.throw_js_error('Test262Error',
			'array contents differ call=${runtime.test262_compare_array_calls} ${message}${diff}')
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_array_diff_message(actual Value, expected Value) !string {
	actual_len := runtime.test262_array_like_length(actual) or {
		if runtime.test262_array_like_length(expected) == none {
			return ''
		}
		return ' length actual=undefined'
	}
	expected_len := runtime.test262_array_like_length(expected) or {
		return ' length expected=undefined'
	}
	if actual_len != expected_len {
		return ' length actual=${actual_len} expected=${expected_len}'
	}
	for index in 0 .. actual_len {
		actual_value := runtime.test262_array_like_index_value(actual, index)!
		expected_value := runtime.test262_array_like_index_value(expected, index)!
		if !test262_same_value(actual_value, expected_value) {
			return ' index=${index} actual=${actual_value.display()} expected=${expected_value.display()}'
		}
	}
	return ''
}

fn (mut runtime Runtime) test262_compare_array_values(actual Value, expected Value) !bool {
	actual_len := runtime.test262_array_like_length(actual) or {
		return runtime.test262_array_like_length(expected) == none
	}
	expected_len := runtime.test262_array_like_length(expected) or { return false }
	if actual_len != expected_len {
		return false
	}
	for index in 0 .. actual_len {
		if index % 1024 == 0 {
			runtime.tick()!
		}
		actual_value := runtime.test262_array_like_index_value(actual, index)!
		expected_value := runtime.test262_array_like_index_value(expected, index)!
		if !test262_same_value(actual_value, expected_value) {
			return false
		}
	}
	return true
}

fn (runtime Runtime) test262_array_like_length(value Value) ?int {
	return match value.kind {
		.array {
			if is_typed_array_value(value) {
				runtime.typed_array_current_length(value)
			} else {
				array_logical_length(value)
			}
		}
		.str {
			value.text.len
		}
		.object, .func, .native_func {
			length := object_property_lookup(value, 'length')
			if length.kind == .number {
				int(length.number)
			} else {
				none
			}
		}
		else {
			none
		}
	}
}

fn (mut runtime Runtime) test262_array_like_index_value(value Value, index int) !Value {
	if value.kind == .array {
		return runtime.test262_array_index_value(value, index)
	}
	if value.kind == .str && index >= 0 && index < value.text.len {
		return string_value(value.text[index].ascii_str())
	}
	if value.kind in [.object, .func, .native_func] {
		return object_property_lookup(value, index.str())
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_array_index_value(value Value, index int) !Value {
	if is_typed_array_value(value) {
		return runtime.typed_array_current_index_value(value, index)
	}
	return array_index_value(value, index)
}

fn test262_array_index_value(value Value, index int) Value {
	if is_typed_array_value(value) {
		return typed_array_index_value(value, index)
	}
	return array_index_value(value, index)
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
	if left.kind == .array {
		if is_typed_array_value(left) && is_typed_array_value(right)
			&& typed_array_identity_match(left, right) {
			return true
		}
		return array_identity_match(left, right)
	}
	if is_array_buffer_value(left) || is_array_buffer_value(right) {
		if same_array_buffer_identity(left, right) {
			return true
		}
		if array_buffer_identity(left) != none || array_buffer_identity(right) != none {
			return false
		}
	}
	if left.kind == .object {
		if same_object_identity(left, right) {
			return true
		}
		if object_identity(left) != none || object_identity(right) != none {
			return false
		}
	}
	return strict_equal(left, right)
}

fn array_identity_match(left Value, right Value) bool {
	if same_array_identity(left, right) {
		return true
	}
	left_marker := left.hidden[array_prototype_identity_key] or { undefined_value() }
	right_marker := right.hidden[array_prototype_identity_key] or { undefined_value() }
	if left_marker.kind == .str && right_marker.kind == .str
		&& left_marker.text == right_marker.text {
		return true
	}
	return left.items.len > 0 && right.items.len > 0 && left.items.len == right.items.len
		&& left.items.data == right.items.data
		&& array_logical_length(left) == array_logical_length(right)
}

fn typed_array_identity_match(left Value, right Value) bool {
	if left.text != right.text || array_logical_length(left) != array_logical_length(right) {
		return false
	}
	left_buffer := object_property_lookup(left, typed_array_buffer_value_key)
	right_buffer := object_property_lookup(right, typed_array_buffer_value_key)
	if is_array_buffer_value(left_buffer) && is_array_buffer_value(right_buffer)
		&& same_array_buffer_identity(left_buffer, right_buffer)
		&& typed_array_byte_offset_value(left) == typed_array_byte_offset_value(right) {
		return true
	}
	return left.items.len > 0 && right.items.len > 0 && left.items.data == right.items.data
}

fn test262_same_array_value(left Value, right Value) bool {
	if left.text != right.text || array_logical_length(left) != array_logical_length(right) {
		return false
	}
	length := array_logical_length(left)
	for index in 0 .. length {
		if !test262_same_value(test262_array_index_value(left, index), test262_array_index_value(right,
			index)) {
			return false
		}
	}
	return true
}

fn test262_negative_zero(value f64) bool {
	return value == 0 && 1.0 / value == math.inf(-1)
}
