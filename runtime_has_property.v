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
	if array_buffer_constructor_species_key(base, key) {
		return true
	}
	if regexp_constructor_species_key(base, key) {
		return true
	}
	if collection_constructor_species_key(base, key) {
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
	if iterator_prototype_is_reference(base) && iterator_prototype_reference_has_property(base, key) {
		return true
	}
	if lazy_reference_object_has_property(base, key) {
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
	if runtime.default_exotic_prototype_has_property(base, key)! {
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

fn (mut runtime Runtime) default_exotic_prototype_has_property(base Value, key string) !bool {
	prototype := runtime.default_exotic_prototype(base) or { return false }
	if same_value_identity(base, prototype) {
		return false
	}
	return runtime.has_property_runtime(prototype, key)!
}

fn (runtime Runtime) default_exotic_prototype(base Value) ?Value {
	if base.kind == .regexp {
		return runtime.current_constructor_prototype('RegExp', builtin_regexp_prototype_object())
	}
	if base.kind == .date {
		return runtime.current_constructor_prototype('Date', builtin_date_prototype_object())
	}
	if base.kind == .promise {
		return runtime.current_constructor_prototype('Promise', builtin_promise_prototype_object())
	}
	if base.kind == .set {
		if base.text == 'WeakSet' {
			return runtime.current_constructor_prototype('WeakSet',
				builtin_weak_set_prototype_object())
		}
		return runtime.current_constructor_prototype('Set', builtin_set_prototype_object())
	}
	if base.kind == .map {
		if base.text == 'WeakMap' {
			return runtime.current_constructor_prototype('WeakMap',
				builtin_weak_map_prototype_object())
		}
		return runtime.current_constructor_prototype('Map', builtin_map_prototype_object())
	}
	return none
}

fn inherited_storage_has_property(base Value, key string) bool {
	if key in base.proto_fields || key in base.proto_hidden {
		return true
	}
	return accessor_get_key(key) in base.proto_hidden || accessor_set_key(key) in base.proto_hidden
}
