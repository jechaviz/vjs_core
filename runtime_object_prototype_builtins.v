module veloscript_core

fn (mut runtime Runtime) call_object_prototype_member(name string, base Value, args []Expr) !Value {
	return match name {
		'hasOwnProperty' { runtime.object_has_own_property_member(base, args) }
		'propertyIsEnumerable' { runtime.object_property_is_enumerable_member(base, args) }
		'isPrototypeOf' { runtime.object_is_prototype_of_member(base, args) }
		'valueOf' { base }
		'toString' { runtime.object_prototype_to_string(base) }
		'toLocaleString' { runtime.object_prototype_to_locale_string(base) }
		else { error('unsupported Object.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_object_prototype_native_values(name string, receiver Value, values []Value) !Value {
	return match name {
		'hasOwnProperty' { runtime.object_has_own_property_values(receiver, values) }
		'propertyIsEnumerable' { runtime.object_property_is_enumerable_values(receiver, values) }
		'isPrototypeOf' { object_is_prototype_of_values(receiver, values) }
		'valueOf' { receiver }
		'toString' { runtime.object_prototype_to_string(receiver) }
		'toLocaleString' { runtime.object_prototype_to_locale_string(receiver) }
		else { error('unsupported Object.prototype.${name}') }
	}
}

fn (mut runtime Runtime) object_has_own_property_member(base Value, args []Expr) !Value {
	return runtime.object_has_own_property_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_property_is_enumerable_member(base Value, args []Expr) !Value {
	return runtime.object_property_is_enumerable_values(base, runtime.eval_argument_values(args)!)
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

fn (runtime Runtime) object_has_own_property_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	key := property_key(values[0])
	if is_runtime_global_object(base) {
		return bool_value(runtime.global_object_own_property(base, key) != none)
	}
	if property := runtime.global_object_own_property(base, key) {
		return bool_value(property.exists)
	}
	return object_has_own_property_values(base, values)
}

fn object_property_is_enumerable_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	property := own_property(base, property_key(values[0]))
	return bool_value(property.exists && property.enumerable)
}

fn (runtime Runtime) object_property_is_enumerable_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	key := property_key(values[0])
	if is_runtime_global_object(base) {
		if property := runtime.global_object_own_property(base, key) {
			return bool_value(property.enumerable)
		}
		return bool_value(false)
	}
	if property := runtime.global_object_own_property(base, key) {
		return bool_value(property.exists && property.enumerable)
	}
	return object_property_is_enumerable_values(base, values)
}

fn object_is_prototype_of_values(base Value, values []Value) Value {
	if values.len == 0 {
		return bool_value(false)
	}
	return bool_value(object_prototype_chain_contains(base, values[0]))
}

fn (mut runtime Runtime) object_prototype_to_string(base Value) !Value {
	if base.kind == .undefined {
		return string_value('[object Undefined]')
	}
	if base.kind == .null {
		return string_value('[object Null]')
	}
	receiver := runtime.object_constructor_value(base)
	tag := runtime.object_to_string_tag_property(base, receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if tag.kind == .str {
		return string_value('[object ${tag.text}]')
	}
	return string_value('[object ${runtime.object_to_string_builtin_tag(base)}]')
}

fn (mut runtime Runtime) object_to_string_tag_property(base Value, receiver Value) !Value {
	if base.kind == .set && base.text == '' {
		return runtime.collection_to_string_tag_property('Set', receiver)
	}
	if base.kind == .map && base.text == '' {
		return runtime.collection_to_string_tag_property('Map', receiver)
	}
	return runtime.object_get_property_value(receiver, property_key(symbol_to_string_tag_value()))!
}

fn (mut runtime Runtime) collection_to_string_tag_property(name string, receiver Value) !Value {
	key := property_key(symbol_to_string_tag_value())
	if value := own_data_property_value(receiver, key) {
		return value
	}
	if getter := own_accessor_getter_value(receiver, key) {
		if is_callable(getter) {
			return runtime.call_callable_value(getter, [], receiver)
		}
		return undefined_value()
	}
	prototype := runtime.current_constructor_prototype(name, collection_prototype_object(name, []))
	value := runtime.prototype_own_property_value(prototype, key, receiver)!
	if value.kind != .undefined || has_own_property(prototype, key) {
		return value
	}
	object_prototype := runtime.current_constructor_prototype('Object',
		builtin_object_prototype_object())
	if stored_own_property_exists(object_prototype, key) {
		return runtime.object_get_property_value_with_receiver(object_prototype, key, receiver)!
	}
	return undefined_value()
}

fn (mut runtime Runtime) object_prototype_to_locale_string(base Value) !Value {
	if base.is_nullish() {
		return runtime.throw_type_error('Object.prototype.toLocaleString receiver is not object coercible')
	}
	receiver := runtime.object_constructor_value(base)
	method := runtime.object_get_property_value_with_receiver(receiver, 'toString', base)!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_callable(method) {
		return runtime.throw_type_error('Object.prototype.toLocaleString toString is not callable')
	}
	return runtime.call_callable_value(method, [], base)
}

fn (runtime Runtime) object_to_string_builtin_tag(base Value) string {
	return match base.kind {
		.boolean {
			'Boolean'
		}
		.number {
			'Number'
		}
		.bigint {
			'BigInt'
		}
		.str {
			'String'
		}
		.symbol {
			'Symbol'
		}
		.array {
			if base.text == '' {
				'Array'
			} else {
				base.text
			}
		}
		.func, .native_func {
			'Function'
		}
		.date {
			'Date'
		}
		.regexp {
			'RegExp'
		}
		.set, .map {
			'Object'
		}
		.promise {
			'Promise'
		}
		.proxy {
			runtime.proxy_object_to_string_tag(base)
		}
		.object {
			if is_error_object_name(base.text) {
				base.text
			} else if base.text in ['Atomics', 'JSON', 'Math', 'Reflect', 'Boolean', 'Number',
				'String'] {
				base.text
			} else {
				'Object'
			}
		}
		else {
			'Object'
		}
	}
}

fn (runtime Runtime) proxy_object_to_string_tag(base Value) string {
	if runtime.proxy_is_revoked(base) {
		return 'Object'
	}
	target := runtime.proxy_target_live(base)
	if target.kind == .array {
		return 'Array'
	}
	if target.kind in [.func, .native_func] {
		return 'Function'
	}
	return 'Object'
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
