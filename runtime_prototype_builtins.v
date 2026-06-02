module veloscript_core

fn (mut runtime Runtime) object_create(args []Expr) !Value {
	return runtime.object_value_with_identity(object_create_values(runtime.eval_argument_values(args)!)!)
}

fn (mut runtime Runtime) object_get_prototype_of(args []Expr) !Value {
	return runtime.object_get_prototype_of_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_get_prototype_of_values(values []Value) !Value {
	if values.len == 0 {
		return runtime.throw_type_error('Object.getPrototypeOf requires an argument')
	}
	base := values[0]
	return match base.kind {
		.object {
			object_prototype_value(base)
		}
		.func {
			if base.has_proto {
				return object_prototype_value(base)
			}
			builtin_function_prototype_object()
		}
		.native_func {
			if is_typed_array_native(base.text) {
				builtin_typed_array_intrinsic_constructor()
			} else if is_error_constructor_native_with_error_parent(base.text) {
				builtin_error_constructor()
			} else {
				builtin_function_prototype_object()
			}
		}
		.array {
			object_prototype_value(base)
		}
		.promise {
			builtin_promise_prototype_object()
		}
		.set, .map {
			object_prototype_value(base)
		}
		else {
			runtime.throw_type_error('Object.getPrototypeOf target is not object coercible')
		}
	}
}

fn (mut runtime Runtime) object_set_prototype_of(args []Expr) !Value {
	result := object_set_prototype_of_values(runtime.eval_argument_values(args)!)!
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	}
	return result
}

fn object_property_lookup(base Value, key string) Value {
	if base.kind == .array {
		if key in base.fields {
			return base.fields[key]
		}
		if key in base.hidden {
			return base.hidden[key]
		}
	}
	if base.kind == .array && is_array_index_property_key(key) {
		index := key.int()
		return array_index_value(base, index)
	}
	if key in base.fields {
		return base.fields[key]
	}
	if key in base.hidden {
		return base.hidden[key]
	}
	if value := string_object_virtual_property(base, key) {
		return value
	}
	if base.kind == .regexp && key == 'lastIndex' {
		return regexp_last_index_value(base)
	}
	if is_typed_array_value(base) {
		if proto := base.hidden[object_prototype_storage_key] {
			value := object_property_lookup(proto, key)
			if value.kind != .undefined || has_property(proto, key) {
				return value
			}
			return undefined_value()
		}
		if proto := base.proto_hidden[object_prototype_storage_key] {
			value := object_property_lookup(proto, key)
			if value.kind != .undefined || has_property(proto, key) {
				return value
			}
			return undefined_value()
		}
	}
	if key in base.proto_fields {
		return base.proto_fields[key]
	}
	if key in base.proto_hidden {
		return base.proto_hidden[key]
	}
	if is_typed_array_value(base) {
		typed_array_property := typed_array_instance_prototype_property_value(base.text, key)
		if typed_array_property.kind != .undefined {
			return typed_array_property
		}
	}
	return undefined_value()
}

fn is_object_like_prototype(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .proxy]
}

fn is_ecmascript_object_value(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .regexp, .date, .set, .map, .promise,
		.proxy]
}

fn is_constructor_return_object(value Value) bool {
	return is_ecmascript_object_value(value)
}

fn has_property(base Value, key string) bool {
	if has_own_property(base, key) {
		return true
	}
	if is_typed_array_value(base) {
		if proto := base.hidden[object_prototype_storage_key] {
			return has_property(proto, key)
		}
		if proto := base.proto_hidden[object_prototype_storage_key] {
			return has_property(proto, key)
		}
		if typed_array_instance_has_prototype_property(base.text, key) {
			return true
		}
	}
	if base.kind in [.object, .array, .func, .native_func, .date] {
		if key in base.proto_fields {
			return true
		}
		if key in base.proto_hidden {
			return true
		}
		if accessor_get_key(key) in base.proto_hidden {
			return true
		}
		if accessor_set_key(key) in base.proto_hidden {
			return true
		}
	}
	return false
}

fn object_prototype_value(base Value) Value {
	if !base.has_proto {
		return null_value()
	}
	if proto := base.hidden[object_prototype_storage_key] {
		if typed_array_intrinsic_prototype_is_reference(proto) {
			return builtin_typed_array_intrinsic_prototype_object()
		}
		return proto
	}
	if proto := base.proto_hidden[array_indexed_prototype_storage_key] {
		if typed_array_intrinsic_prototype_is_reference(proto) {
			return builtin_typed_array_intrinsic_prototype_object()
		}
		return proto
	}
	if proto := base.proto_hidden[object_prototype_storage_key] {
		if typed_array_intrinsic_prototype_is_reference(proto) {
			return builtin_typed_array_intrinsic_prototype_object()
		}
		return proto
	}
	if is_typed_array_value(base) {
		return builtin_typed_array_prototype_object(base.text)
	}
	return object_value_with_hidden(base.proto_fields, base.proto_hidden, '')
}

fn object_value_preserve_prototype(fields map[string]Value, hidden map[string]Value, base Value) Value {
	return Value{
		kind:         .object
		text:         base.text
		fields:       fields.clone()
		hidden:       hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
	}
}

fn inherited_fields(prototype Value) map[string]Value {
	mut fields := prototype.proto_fields.clone()
	for key, value in prototype.fields {
		fields[key] = value
	}
	if prototype.kind == .array {
		for index, item in prototype.items {
			if !array_index_is_hole(prototype, index) {
				fields[index.str()] = item
			}
		}
	}
	return fields
}

fn inherited_hidden(prototype Value) map[string]Value {
	mut hidden := prototype.proto_hidden.clone()
	for key, value in prototype.hidden {
		hidden[key] = value
	}
	if is_object_like_prototype(prototype) {
		hidden[object_prototype_storage_key] = prototype
	}
	if prototype.kind == .array {
		hidden[array_indexed_prototype_storage_key] = prototype
	}
	return hidden
}
