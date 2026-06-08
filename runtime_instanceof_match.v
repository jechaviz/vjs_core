module veloscript_core

fn relational_number(value Value) f64 {
	if value.kind == .bigint {
		return value.text.f64()
	}
	return to_number(value)
}

fn instanceof_match(left Value, right Value) bool {
	if instanceof_prototype_chain_match(left, right) {
		return true
	}
	if temporal_instanceof_prototype_chain(left, right) {
		return true
	}
	if instanceof_function_family_match(left, right) {
		return true
	}
	if instanceof_builtin_identity_match(left, right) {
		return true
	}
	if instanceof_object_identity_match(left, right) {
		return true
	}
	if instanceof_promise_match(left, right) {
		return true
	}
	if instanceof_set_match(left, right) {
		return true
	}
	return false
}

fn instanceof_prototype_chain_match(left Value, right Value) bool {
	if right.kind != .func && right.kind != .native_func {
		return false
	}
	prototype := object_property_lookup(right, 'prototype')
	return object_prototype_chain_contains(prototype, left)
}

fn instanceof_function_family_match(left Value, right Value) bool {
	if left.kind != .func && left.kind != .native_func {
		return false
	}
	if right.kind == .native_func && right.text == 'Global.Function' {
		return true
	}
	if right.kind == .func && right.text == 'Function' {
		return true
	}
	if async_function_instanceof(left, right) {
		return true
	}
	if generator_function_instanceof(left, right) {
		return true
	}
	return async_generator_function_instanceof(left, right)
}

fn instanceof_builtin_identity_match(left Value, right Value) bool {
	if left.kind == .date {
		return instanceof_builtin_name_match(right, 'Date')
	}
	if left.kind == .regexp {
		return instanceof_builtin_name_match(right, 'RegExp')
	}
	return false
}

fn instanceof_builtin_name_match(right Value, name string) bool {
	if right.kind == .func && right.text == name {
		return true
	}
	return right.kind == .native_func && right.text == 'Global.' + name
}

fn instanceof_object_identity_match(left Value, right Value) bool {
	if !instanceof_object_like(left) {
		return false
	}
	if instanceof_object_named_constructor_match(left, right) {
		return true
	}
	if instanceof_object_constructor_match(left, right) {
		return true
	}
	return false
}

fn instanceof_object_like(value Value) bool {
	return value.kind == .object || value.kind == .array
}

fn instanceof_object_named_constructor_match(left Value, right Value) bool {
	if left.text == '' {
		return false
	}
	if right.kind == .func && left.text == right.text {
		return true
	}
	if right.kind == .native_func && right.text == 'Global.' + left.text {
		return true
	}
	return right.kind == .native_func && right.text == 'Global.Error'
		&& is_error_constructor(left.text)
}

fn instanceof_object_constructor_match(left Value, right Value) bool {
	if instanceof_object_base_constructor_match(left, right) {
		return true
	}
	constructor := object_property_lookup(left, 'constructor')
	if right.kind == .native_func && right.text == 'Global.Iterator'
		&& constructor_extends_native_iterator(constructor) {
		return true
	}
	return constructor.kind != .undefined && strict_equal(constructor, right)
}

fn instanceof_object_base_constructor_match(left Value, right Value) bool {
	if object_property_lookup(left, null_prototype_object_key).truthy() {
		return false
	}
	if right.kind == .func && right.text == 'Object' {
		return true
	}
	return right.kind == .native_func && right.text == 'Global.Object'
}

fn instanceof_promise_match(left Value, right Value) bool {
	if left.kind != .promise {
		return false
	}
	constructor := object_property_lookup(left, 'constructor')
	if constructor.kind != .undefined && strict_equal(constructor, right) {
		return true
	}
	if right.kind == .func && (right.text == 'Object' || right.text == 'Promise') {
		return true
	}
	return right.kind == .native_func && right.text == 'Global.Object'
}

fn instanceof_set_match(left Value, right Value) bool {
	if left.kind != .set || left.text != '' {
		return false
	}
	constructor := object_property_lookup(left, 'constructor')
	if constructor.kind != .undefined && strict_equal(constructor, right) {
		return true
	}
	return right.kind == .func && right.text == 'Set'
}
