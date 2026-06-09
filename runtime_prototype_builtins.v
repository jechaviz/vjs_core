module veloscript_core

fn (mut runtime Runtime) object_create(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len == 0 || (values[0].kind != .null && !is_object_like_prototype(values[0])) {
		return runtime.throw_type_error('Object.create prototype must be object or null')
	}
	seed := object_create_values([values[0]]) or { return runtime.throw_type_error(err.msg()) }
	mut result := runtime.object_value_with_identity(seed)
	if values.len > 1 && values[1].kind != .undefined {
		result = runtime.object_define_properties_values_runtime([result, values[1]])!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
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
			builtin_function_prototype_reference()
		}
		.native_func {
			if base.has_proto {
				object_prototype_value(base)
			} else if is_typed_array_native(base.text) {
				builtin_typed_array_intrinsic_constructor()
			} else if is_error_constructor_native_with_error_parent(base.text) {
				builtin_error_constructor()
			} else {
				builtin_function_prototype_reference()
			}
		}
		.array {
			object_prototype_value(base)
		}
		.promise {
			builtin_promise_prototype_object()
		}
		.date {
			object_prototype_value(base)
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
	if global_object_lazy_builtin_property_exists(base, key) {
		return global_binding_marker_value(key)
	}
	function_metadata := function_lazy_metadata_property_value(base, key)
	if function_metadata.kind != .undefined {
		return function_metadata
	}
	user_prototype := user_function_virtual_prototype_value(base, key)
	if user_prototype.kind != .undefined {
		return user_prototype
	}
	if function_prototype_is_reference(base) {
		function_property := function_prototype_reference_property_value(base, key)
		if function_property.kind != .undefined {
			return function_property
		}
	}
	if math_object_is_lazy(base) {
		math_property := math_object_property_value(key)
		if math_property.kind != .undefined {
			return math_property
		}
	}
	if reflect_object_is_lazy(base) {
		reflect_property := reflect_object_property_value(key)
		if reflect_property.kind != .undefined {
			return reflect_property
		}
	}
	if atomics_object_is_lazy(base) {
		atomics_property := atomics_object_property_value(key)
		if atomics_property.kind != .undefined {
			return atomics_property
		}
	}
	if json_object_is_lazy(base) {
		json_property := json_object_property_value(key)
		if json_property.kind != .undefined {
			return json_property
		}
	}
	constructor_property := lazy_constructor_static_property_value(base, key)
	if constructor_property.kind != .undefined {
		return constructor_property
	}
	if test262_object_is_lazy(base) {
		test262_property := test262_object_property_value(key)
		if test262_property.kind != .undefined {
			return test262_property
		}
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
	if is_typed_array_native(base.text) {
		typed_array_static := typed_array_constructor_static_property_value(base, key)
		if typed_array_static.kind != .undefined {
			return typed_array_static
		}
	}
	if typed_array_prototype_is_reference(base) {
		typed_array_property := typed_array_prototype_reference_property_value(base, key)
		if typed_array_property.kind != .undefined {
			return typed_array_property
		}
	}
	if iterator_prototype_is_reference(base) {
		iterator_property := iterator_prototype_reference_property_value(base, key)
		if iterator_property.kind != .undefined {
			return iterator_property
		}
	}
	if promise_prototype_is_reference(base) {
		promise_property := promise_prototype_reference_property_value(base, key)
		if promise_property.kind != .undefined {
			return promise_property
		}
	}
	if regexp_prototype_is_reference(base) {
		regexp_property := regexp_prototype_reference_property_value(base, key)
		if regexp_property.kind != .undefined {
			return regexp_property
		}
	}
	if collection_prototype_is_reference(base) {
		collection_property := collection_prototype_reference_property_value(base, key)
		if collection_property.kind != .undefined {
			return collection_property
		}
	}
	if weak_collection_prototype_is_reference(base) {
		weak_property := weak_collection_prototype_property_value(base, key)
		if weak_property.kind != .undefined {
			return weak_property
		}
	}
	if weak_ref_prototype_is_reference(base) {
		weak_ref_property := weak_ref_prototype_property_value(base, key)
		if weak_ref_property.kind != .undefined {
			return weak_ref_property
		}
	}
	if array_buffer_prototype_is_reference(base) {
		array_buffer_property := array_buffer_prototype_reference_property_value(base, key)
		if array_buffer_property.kind != .undefined {
			return array_buffer_property
		}
	}
	if shared_array_buffer_prototype_is_reference(base) {
		shared_array_buffer_property :=
			shared_array_buffer_prototype_reference_property_value(base, key)
		if shared_array_buffer_property.kind != .undefined {
			return shared_array_buffer_property
		}
	}
	if data_view_prototype_is_reference(base) {
		data_view_property := data_view_prototype_reference_property_value(base, key)
		if data_view_property.kind != .undefined {
			return data_view_property
		}
	}
	if error_prototype_is_reference(base) {
		error_property := error_prototype_reference_property_value(base, key)
		if error_property.kind != .undefined {
			return error_property
		}
	}
	if disposable_stack_prototype_is_reference(base) {
		disposable_property := disposable_stack_prototype_reference_property_value(base, key)
		if disposable_property.kind != .undefined {
			return disposable_property
		}
	}
	if temporal_duration_prototype_is_reference(base) {
		temporal_property := temporal_duration_prototype_reference_property_value(key)
		if temporal_property.kind != .undefined {
			return temporal_property
		}
	}
	if temporal_zoned_date_time_prototype_is_reference(base) {
		temporal_property := temporal_zoned_date_time_prototype_reference_property_value(key)
		if temporal_property.kind != .undefined {
			return temporal_property
		}
	}
	if string_prototype_is_reference(base) {
		string_property := string_prototype_reference_property_value_for_value(base, key)
		if string_property.kind != .undefined {
			return string_property
		}
	}
	if number_prototype_is_reference(base) {
		number_property := number_prototype_reference_property_value(base, key)
		if number_property.kind != .undefined {
			return number_property
		}
	}
	if bigint_prototype_is_reference(base) {
		bigint_property := bigint_prototype_reference_property_value(base, key)
		if bigint_property.kind != .undefined {
			return bigint_property
		}
	}
	if boolean_prototype_is_reference(base) {
		boolean_property := boolean_prototype_reference_property_value(base, key)
		if boolean_property.kind != .undefined {
			return boolean_property
		}
	}
	if symbol_prototype_is_reference(base) {
		symbol_property := symbol_prototype_reference_property_value(base, key)
		if symbol_property.kind != .undefined {
			return symbol_property
		}
	}
	if object_prototype_is_reference(base) {
		object_property := object_prototype_reference_property_value(base, key)
		if object_property.kind != .undefined {
			return object_property
		}
	}
	if date_prototype_is_reference(base) {
		date_property := date_prototype_reference_property_value(base, key)
		if date_property.kind != .undefined {
			return date_property
		}
	}
	if base.kind == .array && array_prototype_reference_is_live_default(base) {
		array_property := array_prototype_reference_property_value(key)
		if array_property.kind != .undefined {
			return array_property
		}
	}
	if proto := base.hidden[object_prototype_storage_key] {
		value := object_property_lookup(proto, key)
		if value.kind != .undefined || has_property(proto, key) {
			return value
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
	if math_object_is_lazy(base) && math_object_has_property(key) {
		return true
	}
	if reflect_object_is_lazy(base) && reflect_object_has_property(key) {
		return true
	}
	if atomics_object_is_lazy(base) && atomics_object_has_property(key) {
		return true
	}
	if lazy_constructor_static_has_property(base, key) {
		return true
	}
	if test262_object_is_lazy(base) && test262_object_has_property(key) {
		return true
	}
	if function_prototype_is_reference(base) && function_prototype_reference_has_property(base, key) {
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
	if is_typed_array_native(base.text) && typed_array_constructor_static_has_property(base, key) {
		return true
	}
	if function_lazy_metadata_key(base, key) {
		return true
	}
	if array_buffer_constructor_species_key(base, key) {
		return true
	}
	if typed_array_prototype_is_reference(base)
		&& typed_array_prototype_reference_has_property(base, key) {
		return true
	}
	if iterator_prototype_is_reference(base) && iterator_prototype_reference_has_property(base, key) {
		return true
	}
	if promise_prototype_is_reference(base) && promise_prototype_reference_has_property(base, key) {
		return true
	}
	if regexp_prototype_is_reference(base) && regexp_prototype_reference_has_property(base, key) {
		return true
	}
	if collection_prototype_is_reference(base)
		&& collection_prototype_reference_has_property(base, key) {
		return true
	}
	if weak_collection_prototype_is_reference(base)
		&& weak_collection_prototype_has_property(base, key) {
		return true
	}
	if weak_ref_prototype_is_reference(base) && weak_ref_prototype_has_property(base, key) {
		return true
	}
	if array_buffer_prototype_is_reference(base)
		&& array_buffer_prototype_reference_has_property(base, key) {
		return true
	}
	if shared_array_buffer_prototype_is_reference(base)
		&& shared_array_buffer_prototype_reference_has_property(base, key) {
		return true
	}
	if data_view_prototype_is_reference(base)
		&& data_view_prototype_reference_has_property(base, key) {
		return true
	}
	if error_prototype_is_reference(base) && error_prototype_reference_has_property(base, key) {
		return true
	}
	if disposable_stack_prototype_is_reference(base)
		&& disposable_stack_prototype_reference_has_property(base, key) {
		return true
	}
	if temporal_duration_prototype_is_reference(base)
		&& temporal_duration_prototype_reference_has_property(key) {
		return true
	}
	if string_prototype_is_reference(base) && string_prototype_reference_has_property(key) {
		return true
	}
	if number_prototype_is_reference(base) && number_prototype_reference_has_property(base, key) {
		return true
	}
	if bigint_prototype_is_reference(base) && bigint_prototype_reference_has_property(base, key) {
		return true
	}
	if boolean_prototype_is_reference(base) && boolean_prototype_reference_has_property(base, key) {
		return true
	}
	if symbol_prototype_is_reference(base) && symbol_prototype_reference_has_property(base, key) {
		return true
	}
	if object_prototype_is_reference(base) && object_prototype_reference_has_property(base, key) {
		return true
	}
	if date_prototype_is_reference(base) && date_prototype_reference_has_property(base, key) {
		return true
	}
	if base.kind == .array && array_prototype_reference_is_live_default(base)
		&& array_prototype_reference_has_property(key) {
		return true
	}
	if base.kind in [.object, .array, .func, .native_func, .date] {
		if proto := base.hidden[object_prototype_storage_key] {
			if has_property(proto, key) {
				return true
			}
		}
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
	if object_prototype_is_reference(base) {
		return null_value()
	}
	if typed_array_prototype_is_reference(base) {
		return builtin_typed_array_intrinsic_prototype_reference()
	}
	if error_prototype_is_reference(base) {
		if base.text == 'Error' {
			return builtin_object_prototype_reference()
		}
		return error_prototype_value('Error')
	}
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
