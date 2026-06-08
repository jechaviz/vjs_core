module veloscript_core

fn relational_number(value Value) f64 {
	if value.kind == .bigint {
		return value.text.f64()
	}
	return to_number(value)
}

fn instanceof_match(left Value, right Value) bool {
	if right.kind in [.func, .native_func] {
		prototype := object_property_lookup(right, 'prototype')
		if object_prototype_chain_contains(prototype, left) {
			return true
		}
	}
	if temporal_instanceof_prototype_chain(left, right) {
		return true
	}
	if left.kind in [.func, .native_func] && right.kind == .native_func
		&& right.text == 'Global.Function' {
		return true
	}
	if async_function_instanceof(left, right) {
		return true
	}
	if generator_function_instanceof(left, right) {
		return true
	}
	if async_generator_function_instanceof(left, right) {
		return true
	}
	if left.kind in [.func, .native_func] && right.kind == .func && right.text == 'Function' {
		return true
	}
	if left.kind == .date && right.kind == .native_func && right.text == 'Global.Date' {
		return true
	}
	if left.kind == .date && right.kind == .func && right.text == 'Date' {
		return true
	}
	if left.kind == .regexp && right.kind == .native_func && right.text == 'Global.RegExp' {
		return true
	}
	if left.kind == .regexp && right.kind == .func && right.text == 'RegExp' {
		return true
	}
	if (left.kind == .object || left.kind == .array) && left.text != '' {
		if right.kind == .func && left.text == right.text {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.${left.text}' {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.Error'
			&& is_error_constructor(left.text) {
			return true
		}
	}
	if left.kind == .object || left.kind == .array {
		if ((right.kind == .func && right.text == 'Object')
			|| (right.kind == .native_func && right.text == 'Global.Object'))
			&& !object_property_lookup(left, null_prototype_object_key).truthy() {
			return true
		}
		constructor := object_property_lookup(left, 'constructor')
		if right.kind == .native_func && right.text == 'Global.Iterator'
			&& constructor_extends_native_iterator(constructor) {
			return true
		}
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
	}
	if left.kind == .promise {
		constructor := object_property_lookup(left, 'constructor')
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
		if right.kind == .func && right.text in ['Object', 'Promise'] {
			return true
		}
		if right.kind == .native_func && right.text == 'Global.Object' {
			return true
		}
	}
	if left.kind == .set && left.text == '' {
		constructor := object_property_lookup(left, 'constructor')
		if constructor.kind != .undefined && strict_equal(constructor, right) {
			return true
		}
		if right.kind == .func && right.text == 'Set' {
			return true
		}
	}
	return false
}
