module veloscript_core

fn reflect_is_constructor(value Value) bool {
	return match value.kind {
		.func { true }
		.native_func { is_constructible_global_native(value.text) }
		else { false }
	}
}

fn (runtime Runtime) reflect_is_constructor_value(value Value) bool {
	if value.kind == .proxy {
		return runtime.reflect_is_constructor_value(proxy_target(value))
	}
	if is_bound_function(value) {
		slot := int(value.number)
		if slot < 0 || slot >= runtime.bound_functions.len {
			return false
		}
		return runtime.reflect_is_constructor_value(runtime.bound_functions[slot].target)
	}
	return reflect_is_constructor(value)
}

fn (mut runtime Runtime) reflect_apply_new_target(value Value, target Value, new_target Value) !Value {
	if reflect_same_constructor(target, new_target) {
		return value
	}
	if !reflect_constructed_value_accepts_new_target(value) {
		return value
	}
	return runtime.reflect_object_with_constructor(value, new_target)
}

fn (mut runtime Runtime) reflect_apply_new_target_with_prototype(value Value, target Value, new_target Value, prototype Value) !Value {
	if reflect_same_constructor(target, new_target) {
		return value
	}
	if !reflect_constructed_value_accepts_new_target(value) {
		return value
	}
	return runtime.reflect_object_with_constructor_prototype(value, new_target, prototype)
}

fn reflect_constructed_value_accepts_new_target(value Value) bool {
	return value.kind == .object || value.kind == .func || value.kind == .regexp
		|| value.kind == .date || value.kind == .set || value.kind == .map
		|| is_typed_array_value(value)
}

fn reflect_same_constructor(left Value, right Value) bool {
	if is_bound_function(left) || is_bound_function(right) {
		return same_value(left, right)
	}
	return left.kind == right.kind && left.text == right.text
}

fn (mut runtime Runtime) reflect_object_with_constructor(value Value, new_target Value) !Value {
	mut fields := value.fields.clone()
	for method_name, method in reflect_constructor_methods(new_target) {
		fields[method_name] = method
	}
	prototype := runtime.reflect_new_target_prototype(new_target,
		reflect_constructed_fallback_prototype_name(value))!
	if runtime.throwing {
		return prototype
	}
	return runtime.reflect_object_with_constructor_prototype(value_with_fields(value, fields),
		new_target, prototype)
}

fn (mut runtime Runtime) reflect_object_with_constructor_prototype(value Value, new_target Value, prototype Value) !Value {
	if is_typed_array_value(value) {
		return runtime.reflect_typed_array_with_constructor_prototype(value, new_target, prototype)
	}
	if value.kind == .regexp {
		return runtime.reflect_regexp_with_constructor_prototype(value, prototype)
	}
	if value.kind == .set || value.kind == .map {
		return runtime.collection_value_with_identity(collection_value_with_prototype(value,
			prototype))
	}
	has_proto := is_object_like_prototype(prototype)
	mut hidden := value.hidden.clone()
	if has_proto {
		hidden[object_prototype_storage_key] = prototype
	}
	if value.kind == .date {
		return Value{
			...value
			hidden:       hidden
			has_proto:    has_proto
			proto_fields: if has_proto {
				inherited_fields(prototype)
			} else {
				value.proto_fields.clone()
			}
			proto_hidden: if has_proto {
				inherited_hidden(prototype)
			} else {
				value.proto_hidden.clone()
			}
		}
	}
	if value.kind == .func {
		return Value{
			...value
			hidden:       hidden
			has_proto:    has_proto
			proto_fields: if has_proto {
				inherited_fields(prototype)
			} else {
				value.proto_fields.clone()
			}
			proto_hidden: if has_proto {
				inherited_hidden(prototype)
			} else {
				value.proto_hidden.clone()
			}
		}
	}
	result := Value{
		kind:         .object
		text:         reflect_result_name(value, new_target)
		fields:       value.fields.clone()
		hidden:       hidden
		has_proto:    has_proto
		proto_fields: if has_proto {
			inherited_fields(prototype)
		} else {
			value.proto_fields.clone()
		}
		proto_hidden: if has_proto {
			inherited_hidden(prototype)
		} else {
			value.proto_hidden.clone()
		}
		extensible:   value.extensible
		sealed:       value.sealed
		frozen:       value.frozen
		items:        value.items.clone()
	}
	return runtime.object_value_with_identity(result)
}

fn reflect_constructed_fallback_prototype_name(value Value) string {
	if is_async_function(value) {
		return 'AsyncFunction'
	}
	if is_generator_function(value) {
		return 'GeneratorFunction'
	}
	if is_async_generator_function(value) {
		return 'AsyncGeneratorFunction'
	}
	if value.kind == .func {
		return 'Function'
	}
	if value.kind == .date {
		return 'Date'
	}
	if value.kind == .set {
		if value.text == 'WeakSet' {
			return 'WeakSet'
		}
		return 'Set'
	}
	if value.kind == .map {
		if value.text == 'WeakMap' {
			return 'WeakMap'
		}
		return 'Map'
	}
	if value.kind == .object && value.text == '' {
		return 'Object'
	}
	return value.text
}

fn (mut runtime Runtime) reflect_typed_array_with_constructor_prototype(value Value, _new_target Value, prototype Value) Value {
	has_proto := is_object_like_prototype(prototype)
	mut hidden := value.hidden.clone()
	if has_proto {
		hidden[object_prototype_storage_key] = prototype
	}
	result := Value{
		kind:         .array
		text:         value.text
		fields:       value.fields.clone()
		hidden:       hidden
		has_proto:    has_proto
		proto_fields: if has_proto {
			inherited_fields(prototype)
		} else {
			value.proto_fields.clone()
		}
		proto_hidden: if has_proto {
			inherited_hidden(prototype)
		} else {
			value.proto_hidden.clone()
		}
		extensible:   value.extensible
		sealed:       value.sealed
		frozen:       value.frozen
		items:        value.items.clone()
		flags:        value.flags
	}
	return runtime.array_value_with_identity(result)
}

fn (mut runtime Runtime) reflect_regexp_with_constructor_prototype(value Value, prototype Value) Value {
	has_proto := is_object_like_prototype(prototype)
	mut hidden := value.hidden.clone()
	if has_proto {
		hidden[object_prototype_storage_key] = prototype
	}
	result := Value{
		...value
		hidden:       hidden
		has_proto:    has_proto
		proto_fields: if has_proto {
			inherited_fields(prototype)
		} else {
			value.proto_fields.clone()
		}
		proto_hidden: if has_proto {
			inherited_hidden(prototype)
		} else {
			value.proto_hidden.clone()
		}
	}
	return runtime.regexp_value_preserve_identity(value, result)
}

fn reflect_result_name(value Value, new_target Value) string {
	if is_array_buffer_value(value) || is_data_view_value(value) {
		return value.text
	}
	if is_typed_array_value(value) {
		return value.text
	}
	return reflect_constructor_name(new_target)
}

fn reflect_constructor_methods(value Value) map[string]Value {
	if value.kind == .func {
		return value.methods.clone()
	}
	return {}
}

fn reflect_constructor_name(value Value) string {
	if value.kind == .native_func && value.text.starts_with('Global.') {
		return value.text.all_after('Global.')
	}
	return value.text
}
