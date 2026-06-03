module veloscript_core

fn (mut runtime Runtime) has_property_runtime(base Value, key string) !bool {
	if base.kind == .proxy {
		return runtime.proxy_has(base, key)!
	}
	if is_typed_array_value(base) {
		return runtime.typed_array_has_property(base, key)!
	}
	return runtime.ordinary_has_property_runtime(base, key)
}

fn (mut runtime Runtime) ordinary_has_property_runtime(base Value, key string) !bool {
	if has_own_property(base, key) {
		return true
	}
	if is_typed_array_native(base.text) && typed_array_constructor_static_has_property(base, key) {
		return true
	}
	if function_lazy_metadata_key(base, key) {
		return true
	}
	if function_prototype_is_reference(base) && function_prototype_reference_has_property(base, key) {
		return true
	}
	if array_buffer_constructor_species_key(base, key) {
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
	if promise_constructor_is_lazy(base) && promise_constructor_static_has_property(key) {
		return true
	}
	if array_constructor_is_lazy(base) && array_constructor_static_has_property(key) {
		return true
	}
	if object_constructor_is_lazy(base) && object_constructor_static_has_property(key) {
		return true
	}
	if test262_object_is_lazy(base) && test262_object_has_property(key) {
		return true
	}
	if number_constructor_is_lazy(base) && number_constructor_static_has_property(key) {
		return true
	}
	if regexp_constructor_is_lazy(base) && regexp_constructor_has_property(key) {
		return true
	}
	if symbol_constructor_is_lazy(base) && symbol_constructor_static_has_property(key) {
		return true
	}
	if string_prototype_is_reference(base) && string_prototype_reference_has_property(key) {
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
	if number_prototype_is_reference(base) && number_prototype_reference_has_property(base, key) {
		return true
	}
	if object_prototype_is_reference(base) && object_prototype_reference_has_property(base, key) {
		return true
	}
	if weak_collection_prototype_is_reference(base)
		&& weak_collection_prototype_has_property(base, key) {
		return true
	}
	if weak_ref_prototype_is_reference(base) && weak_ref_prototype_has_property(base, key) {
		return true
	}
	if data_view_prototype_is_reference(base)
		&& data_view_prototype_reference_has_property(base, key) {
		return true
	}
	if error_prototype_is_reference(base) && error_prototype_reference_has_property(base, key) {
		return true
	}
	if prototype := runtime.live_stored_prototype(base) {
		return runtime.has_property_runtime(prototype, key)!
	}
	if base.kind in [.object, .array, .func, .native_func, .date] {
		if key in base.proto_fields || key in base.proto_hidden {
			return true
		}
		if accessor_get_key(key) in base.proto_hidden || accessor_set_key(key) in base.proto_hidden {
			return true
		}
	}
	return false
}
