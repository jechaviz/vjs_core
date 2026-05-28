module veloscript_core

fn (mut runtime Runtime) call_object_prototype_member(name string, base Value, args []Expr) !Value {
	return match name {
		'hasOwnProperty' { runtime.object_has_own_property_member(base, args) }
		'propertyIsEnumerable' { runtime.object_property_is_enumerable_member(base, args) }
		'isPrototypeOf' { runtime.object_is_prototype_of_member(base, args) }
		'valueOf' { base }
		'toString', 'toLocaleString' { object_prototype_to_string(base) }
		else { error('unsupported Object.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_object_prototype_native_values(name string, receiver Value, values []Value) !Value {
	return match name {
		'hasOwnProperty' { object_has_own_property_values(receiver, values) }
		'propertyIsEnumerable' { object_property_is_enumerable_values(receiver, values) }
		'isPrototypeOf' { object_is_prototype_of_values(receiver, values) }
		'valueOf' { receiver }
		'toString', 'toLocaleString' { object_prototype_to_string(receiver) }
		else { error('unsupported Object.prototype.${name}') }
	}
}

fn (mut runtime Runtime) object_has_own_property_member(base Value, args []Expr) !Value {
	return object_has_own_property_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_property_is_enumerable_member(base Value, args []Expr) !Value {
	return object_property_is_enumerable_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_is_prototype_of_member(base Value, args []Expr) !Value {
	return object_is_prototype_of_values(base, runtime.eval_argument_values(args)!)
}

fn object_has_own_property_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	return bool_value(has_own_property(base, property_key(values[0])))
}

fn object_property_is_enumerable_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	property := own_property(base, property_key(values[0]))
	return bool_value(property.exists && property.enumerable)
}

fn object_is_prototype_of_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	return bool_value(object_prototype_chain_contains(base, values[0]))
}

fn object_prototype_to_string(base Value) Value {
	if is_error_object_name(base.text) {
		return error_to_string(base)
	}
	if base.kind == .array {
		name := if base.text == '' { 'Array' } else { base.text }
		return string_value('[object ${name}]')
	}
	if base.kind == .func || base.kind == .native_func {
		return string_value('[object Function]')
	}
	tag := object_property_lookup(base, property_key(symbol_to_string_tag_value()))
	if tag.kind == .str {
		return string_value('[object ${tag.text}]')
	}
	if base.kind == .object && base.text in ['Atomics', 'JSON', 'Math', 'Reflect'] {
		return string_value('[object ${base.text}]')
	}
	return string_value(base.display())
}

fn is_object_prototype_builtin(name string) bool {
	return name in ['hasOwnProperty', 'propertyIsEnumerable', 'isPrototypeOf', 'valueOf', 'toString',
		'toLocaleString']
}

fn object_prototype_chain_contains(prototype Value, value Value) bool {
	if !is_object_like_prototype(prototype) {
		return false
	}
	if value.kind in [.func, .native_func] {
		return function_object_prototype_chain_contains(prototype)
	}
	if value.kind !in [.object, .array] || !value.has_proto {
		return false
	}
	mut cursor := value
	for _ in 0 .. 1024 {
		stored := direct_prototype_value(cursor) or {
			return object_prototype_chain_contains_legacy(prototype, value)
		}
		if stored.kind == .null {
			return false
		}
		if same_prototype_reference(stored, prototype) {
			return true
		}
		if !is_object_like_prototype(stored) {
			return false
		}
		cursor = stored
	}
	return false
}

fn direct_prototype_value(value Value) ?Value {
	if stored := value.hidden[object_prototype_storage_key] {
		return stored
	}
	if stored := value.proto_hidden[array_indexed_prototype_storage_key] {
		return stored
	}
	if stored := value.proto_hidden[object_prototype_storage_key] {
		return stored
	}
	return none
}

fn same_prototype_reference(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .object {
		left_id := object_identity(left) or { '' }
		right_id := object_identity(right) or { '' }
		if left_id != '' || right_id != '' {
			return left_id != '' && left_id == right_id
		}
	}
	if left.kind == .array {
		left_id := array_identity(left) or { '' }
		right_id := array_identity(right) or { '' }
		if left_id != '' || right_id != '' {
			return left_id != '' && left_id == right_id
		}
	}
	return strict_equal(left, right)
}

fn object_prototype_chain_contains_legacy(prototype Value, value Value) bool {
	fields := inherited_fields(prototype)
	hidden := inherited_hidden(prototype)
	if fields.len == 0 && hidden.len == 0 {
		return value.proto_fields.len == 0 && value.proto_hidden.len == 0
	}
	for key, expected in fields {
		actual := value.proto_fields[key] or { return false }
		if !strict_equal(actual, expected) {
			return false
		}
	}
	for key, expected in hidden {
		actual := value.proto_hidden[key] or { return false }
		if !strict_equal(actual, expected) {
			return false
		}
	}
	return true
}

fn function_object_prototype_chain_contains(prototype Value) bool {
	return is_function_prototype_object_value(prototype)
		|| is_object_prototype_object_value(prototype)
}

fn is_function_prototype_object_value(value Value) bool {
	return value.kind == .object && value.text == 'Function'
		&& object_property_lookup(value, 'call').kind == .native_func
		&& object_property_lookup(value, 'apply').kind == .native_func
}

fn is_object_prototype_object_value(value Value) bool {
	return value.kind == .object && value.text == 'Object'
		&& object_property_lookup(value, 'hasOwnProperty').kind == .native_func
		&& object_property_lookup(value, 'isPrototypeOf').kind == .native_func
}
