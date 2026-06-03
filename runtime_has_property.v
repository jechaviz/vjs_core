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
	if stored_own_property_exists(base, key) {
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
	if lazy_constructor_static_has_property(base, key) {
		return true
	}
	if test262_object_is_lazy(base) && test262_object_has_property(key) {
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
	if bigint_prototype_is_reference(base) && bigint_prototype_reference_has_property(base, key) {
		return true
	}
	if symbol_prototype_is_reference(base) && symbol_prototype_reference_has_property(base, key) {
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
	if temporal_zoned_date_time_prototype_is_reference(base)
		&& temporal_zoned_date_time_prototype_reference_has_property(key) {
		return true
	}
	if prototype := runtime.live_stored_prototype(base) {
		return runtime.has_property_runtime(prototype, key)!
	}
	if base.kind == .array && runtime.live_default_array_prototype_has_property(base, key)! {
		return true
	}
	if is_ecmascript_object_value(base) && inherited_storage_has_property(base, key) {
		return true
	}
	return false
}

fn (mut runtime Runtime) live_default_array_prototype_has_property(base Value, key string) !bool {
	prototype := array_stored_prototype(base) or { return false }
	if !array_prototype_reference_is_live_default(prototype) {
		return false
	}
	current := runtime.current_array_prototype()
	if same_value_identity(base, current) {
		return false
	}
	return runtime.has_property_runtime(current, key)!
}

fn inherited_storage_has_property(base Value, key string) bool {
	if key in base.proto_fields || key in base.proto_hidden {
		return true
	}
	return accessor_get_key(key) in base.proto_hidden || accessor_set_key(key) in base.proto_hidden
}
