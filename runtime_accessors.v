module vjs_core

const accessor_get_prefix = '__veloscript_accessor_get__:'
const accessor_set_prefix = '__veloscript_accessor_set__:'

fn accessor_get_key(key string) string {
	return accessor_get_prefix + key
}

fn accessor_set_key(key string) string {
	return accessor_set_prefix + key
}

fn accessor_visible_key(key string) string {
	if key.starts_with(accessor_get_prefix) {
		return key[accessor_get_prefix.len..]
	}
	if key.starts_with(accessor_set_prefix) {
		return key[accessor_set_prefix.len..]
	}
	return key
}

fn is_accessor_storage_key(key string) bool {
	return key.starts_with(accessor_get_prefix) || key.starts_with(accessor_set_prefix)
}

fn (mut runtime Runtime) object_get_property_value(base Value, key string) !Value {
	if base.kind == .proxy {
		return runtime.proxy_get(base, key)
	}
	if is_compact_global_object_reference(base) {
		live := runtime.global_this_value()
		if same_object_identity(base, live) && !is_compact_global_object_reference(live) {
			return runtime.object_get_property_value(live, key)
		}
	}
	if value := runtime.document_object_property_value(base, key) {
		return value
	}
	if value := runtime.global_object_data_property_value(base, key) {
		return value
	}
	if value := own_data_property_value(base, key) {
		return runtime.live_identity_value(value)
	}
	if value := string_object_virtual_property(base, key) {
		return value
	}
	if typed_array_constructor_species_key(base, key) {
		return base
	}
	if array_buffer_constructor_species_key(base, key) {
		return base
	}
	if regexp_constructor_species_key(base, key) {
		return base
	}
	if collection_constructor_species_key(base, key) {
		return base
	}
	if function_restricted_accessor_read(base, key) {
		return runtime.throw_type_error('Function ${key} is restricted')
	}
	if key == 'caller' && base.kind in [.func, .native_func] && !is_bound_function(base)
		&& !function_uses_restricted_caller_accessor(base) && accessor_get_key(key) !in base.hidden
		&& accessor_set_key(key) !in base.hidden {
		return runtime.function_caller_property_value(base)
	}
	function_metadata := function_lazy_metadata_property_value(base, key)
	if function_metadata.kind != .undefined {
		return function_metadata
	}
	user_prototype := user_function_virtual_prototype_value(base, key)
	if user_prototype.kind != .undefined {
		return user_prototype
	}
	if error_constructor_is_lazy(base) {
		value := error_constructor_static_property_value(base, key)
		if value.kind != .undefined {
			return value
		}
	}
	if getter := own_accessor_getter_value(base, key) {
		if is_callable(getter) {
			value, updated := runtime.call_callable_value_with_this_result(getter, [], base)!
			runtime.sync_last_call_function_closure_to_live_bindings()
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return value
		}
		return undefined_value()
	}
	lazy_reference_value := lazy_reference_object_property_value(base, key)
	if lazy_reference_value.kind != .undefined {
		return lazy_reference_value
	}
	lazy_static_value := lazy_static_object_property_value(base, key)
	if lazy_static_value.kind != .undefined {
		return runtime.live_identity_value(lazy_static_value)
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		value := typed_array_intrinsic_prototype_reference_property_value(key)
		if value.kind != .undefined {
			return value
		}
		if key == property_key(symbol_to_string_tag_value()) {
			return undefined_value()
		}
	}
	mut used_live_stored_prototype := false
	if prototype := runtime.live_stored_prototype(base) {
		used_live_stored_prototype = true
		value := runtime.prototype_own_property_value(prototype, key, base)!
		if value.kind != .undefined || has_own_property(prototype, key) {
			return value
		}
		inherited := object_property_lookup(prototype, key)
		if inherited.kind != .undefined || has_property(prototype, key) {
			return inherited
		}
		if is_typed_array_value(base) {
			return undefined_value()
		}
	}
	if is_typed_array_value(base) {
		outcome := runtime.typed_array_default_prototype_get(base.text, key, base)!
		if outcome.found {
			return outcome.value
		}
	}
	mut value := undefined_value()
	if !used_live_stored_prototype {
		inherited_getter := object_property_lookup(base, accessor_get_key(key))
		if is_callable(inherited_getter) {
			getter_value, updated := runtime.call_callable_value_with_this_result(inherited_getter,
				[], base)!
			runtime.sync_last_call_function_closure_to_live_bindings()
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return getter_value
		}
		value = object_property_lookup(base, key)
	}
	if value.kind == .undefined && has_own_property(base, key) {
		return value
	}
	if value.kind == .undefined && base.kind in [.func, .native_func] {
		function_prototype_value := runtime.current_function_prototype_property_value(key, base)!
		if function_prototype_value.kind != .undefined {
			return function_prototype_value
		}
		return runtime.current_object_prototype_property_value(key, base)!
	}
	if value.kind == .undefined && base.kind == .regexp {
		return runtime.current_regexp_prototype_property(key)
	}
	if value.kind == .undefined && base.kind == .array && base.text != 'Arguments'
		&& !is_typed_array_value(base) {
		array_prototype_value := runtime.current_array_prototype_property(key)
		if array_prototype_value.kind != .undefined {
			return array_prototype_value
		}
	}
	if value.kind == .undefined && base.kind == .promise {
		prototype := runtime.current_constructor_prototype('Promise',
			builtin_promise_prototype_object())
		return runtime.prototype_own_property_value(prototype, key, base)!
	}
	if value.kind == .undefined && base.kind == .date {
		return runtime.current_date_prototype_property_value(key, base)!
	}
	if value.kind == .undefined && base.kind in [.object, .array] {
		return runtime.current_object_prototype_property_value(key, base)!
	}
	if value.kind == .undefined {
		primitive_value := runtime.current_primitive_prototype_property_value(base, key)!
		if primitive_value.kind != .undefined {
			return primitive_value
		}
	}
	return value
}

fn function_uses_restricted_caller_accessor(value Value) bool {
	return value.body_strict || is_generator_function(value) || is_async_function(value)
		|| is_async_generator_function(value)
}

fn (mut runtime Runtime) object_get_property_value_with_receiver(base Value, key string, receiver Value) !Value {
	if base.kind == .proxy {
		return runtime.proxy_get(base, key)
	}
	if value := runtime.document_object_property_value(base, key) {
		return value
	}
	if value := runtime.global_object_data_property_value(base, key) {
		return value
	}
	if value := own_data_property_value(base, key) {
		return runtime.live_identity_value(value)
	}
	if value := string_object_virtual_property(base, key) {
		return value
	}
	if typed_array_constructor_species_key(base, key) {
		return receiver
	}
	if array_buffer_constructor_species_key(base, key) {
		return receiver
	}
	if collection_constructor_species_key(base, key) {
		return receiver
	}
	function_metadata := function_lazy_metadata_property_value(base, key)
	if function_metadata.kind != .undefined {
		return function_metadata
	}
	user_prototype := user_function_virtual_prototype_value(base, key)
	if user_prototype.kind != .undefined {
		return user_prototype
	}
	if getter := own_accessor_getter_value(base, key) {
		if is_callable(getter) {
			value, updated := runtime.call_callable_value_with_this_result(getter, [], receiver)!
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return value
		}
		return undefined_value()
	}
	lazy_reference_value := lazy_reference_object_property_value(base, key)
	if lazy_reference_value.kind != .undefined {
		return lazy_reference_value
	}
	lazy_static_value := lazy_static_object_property_value(base, key)
	if lazy_static_value.kind != .undefined {
		return runtime.live_identity_value(lazy_static_value)
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		value := typed_array_intrinsic_prototype_reference_property_value(key)
		if value.kind != .undefined {
			return value
		}
		if key == property_key(symbol_to_string_tag_value()) {
			return undefined_value()
		}
	}
	mut used_live_stored_prototype := false
	if prototype := runtime.live_stored_prototype(base) {
		used_live_stored_prototype = true
		value := runtime.prototype_own_property_value(prototype, key, receiver)!
		if value.kind != .undefined || has_own_property(prototype, key) {
			return value
		}
		inherited := object_property_lookup(prototype, key)
		if inherited.kind != .undefined || has_property(prototype, key) {
			return inherited
		}
		if is_typed_array_value(base) {
			return undefined_value()
		}
	}
	if is_typed_array_value(base) {
		outcome := runtime.typed_array_default_prototype_get(base.text, key, receiver)!
		if outcome.found {
			return outcome.value
		}
	}
	mut value := undefined_value()
	if !used_live_stored_prototype {
		inherited_getter := object_property_lookup(base, accessor_get_key(key))
		if is_callable(inherited_getter) {
			getter_value, updated := runtime.call_callable_value_with_this_result(inherited_getter,
				[], receiver)!
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return getter_value
		}
		value = object_property_lookup(base, key)
	}
	if value.kind == .undefined && has_own_property(base, key) {
		return value
	}
	if value.kind == .undefined && base.kind in [.func, .native_func] {
		function_prototype_value :=
			runtime.current_function_prototype_property_value(key, receiver)!
		if function_prototype_value.kind != .undefined {
			return function_prototype_value
		}
		return runtime.current_object_prototype_property_value(key, receiver)!
	}
	if value.kind == .undefined && base.kind == .regexp {
		return runtime.current_regexp_prototype_property(key)
	}
	if value.kind == .undefined && base.kind == .array && base.text != 'Arguments'
		&& !is_typed_array_value(base) {
		array_prototype_value := runtime.current_array_prototype_property(key)
		if array_prototype_value.kind != .undefined {
			return array_prototype_value
		}
	}
	if value.kind == .undefined && base.kind == .promise {
		prototype := runtime.current_constructor_prototype('Promise',
			builtin_promise_prototype_object())
		return runtime.prototype_own_property_value(prototype, key, receiver)!
	}
	if value.kind == .undefined && base.kind == .date {
		return runtime.current_date_prototype_property_value(key, receiver)!
	}
	if value.kind == .undefined && base.kind in [.object, .array] {
		return runtime.current_object_prototype_property_value(key, receiver)!
	}
	if value.kind == .undefined {
		primitive_value := runtime.current_primitive_prototype_property_value(base, key)!
		if primitive_value.kind != .undefined {
			return primitive_value
		}
	}
	return value
}

fn (mut runtime Runtime) current_function_prototype_property_value(key string, receiver Value) !Value {
	function_ctor := runtime.lookup('Function') or { return undefined_value() }
	prototype := object_property_lookup(function_ctor, 'prototype')
	if prototype.kind != .object {
		return undefined_value()
	}
	return runtime.prototype_own_property_value(prototype, key, receiver)!
}

fn (mut runtime Runtime) current_object_prototype_property_value(key string, receiver Value) !Value {
	prototype := runtime.current_constructor_prototype_existing('Object') or {
		if !is_object_prototype_builtin(key) {
			return undefined_value()
		}
		builtin_object_prototype_reference()
	}
	return runtime.prototype_own_property_value(prototype, key, receiver)!
}

fn (mut runtime Runtime) current_date_prototype_property_value(key string, receiver Value) !Value {
	prototype := runtime.current_constructor_prototype('Date', builtin_date_prototype_object())
	property := runtime.prototype_own_property_value(prototype, key, receiver)!
	if property.kind != .undefined || has_own_property(prototype, key) {
		return property
	}
	inherited := object_property_lookup(prototype, key)
	if inherited.kind != .undefined || has_property(prototype, key) {
		return inherited
	}
	return runtime.current_object_prototype_property_value(key, receiver)!
}

fn (mut runtime Runtime) prototype_own_property_value(prototype Value, key string, receiver Value) !Value {
	if value := own_data_property_value(prototype, key) {
		return value
	}
	virtual_data := virtual_prototype_data_property_value(prototype, key)
	if virtual_data.kind != .undefined {
		return virtual_data
	}
	if value := virtual_species_accessor_receiver_value(prototype, key, receiver) {
		return value
	}
	getter_key := accessor_get_key(key)
	getter := if getter_key in prototype.hidden {
		prototype.hidden[getter_key]
	} else {
		undefined_value()
	}
	if is_callable(getter) {
		value, updated := runtime.call_callable_value_with_this_result(getter, [], receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	lazy_reference_value := lazy_reference_object_property_value(prototype, key)
	if lazy_reference_value.kind != .undefined {
		return lazy_reference_value
	}
	constructor_static_value := lazy_constructor_static_property_value(prototype, key)
	if constructor_static_value.kind != .undefined {
		return constructor_static_value
	}
	inherited_getter := object_property_lookup(prototype, getter_key)
	if is_callable(inherited_getter) {
		value, updated := runtime.call_callable_value_with_this_result(inherited_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if error_constructor_is_lazy(prototype) {
		value := error_constructor_static_property_value(prototype, key)
		if value.kind != .undefined {
			return value
		}
	}
	if function_prototype_is_reference(prototype)
		&& function_prototype_reference_has_property(prototype, key) {
		return function_prototype_reference_property_value(prototype, key)
	}
	if promise_prototype_is_reference(prototype)
		&& promise_prototype_reference_has_property(prototype, key) {
		return promise_prototype_reference_property_value(prototype, key)
	}
	if iterator_prototype_is_reference(prototype)
		&& (key == 'constructor' || key == property_key(symbol_to_string_tag_value())) {
		reference_getter := iterator_prototype_reference_property_value(prototype,
			accessor_get_key(key))
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if temporal_duration_prototype_is_reference(prototype) {
		// methods are created on demand, as for ZonedDateTime below
		method := temporal_duration_prototype_reference_property_value(key)
		if method.kind != .undefined {
			return method
		}
	}
	if temporal_duration_prototype_is_reference(prototype)
		&& key in temporal_duration_prototype_accessor_names() {
		reference_getter := temporal_duration_prototype_getter(key)
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if temporal_zoned_date_time_prototype_is_reference(prototype) {
		property := temporal_zoned_date_time_prototype_reference_property_value(key)
		if property.kind != .undefined {
			return property
		}
		if temporal_zoned_date_time_accessor_name(key) {
			reference_getter := temporal_zoned_date_time_prototype_getter(key)
			value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
				receiver)!
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return value
		}
	}
	if data_view_prototype_is_reference(prototype) && is_data_view_accessor_name(key) {
		reference_getter := data_view_prototype_getter(key)
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if disposable_stack_prototype_is_reference(prototype) && key == 'disposed' {
		reference_getter := disposable_stack_accessor_getter(prototype.text)
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if array_buffer_prototype_is_reference(prototype)
		&& is_array_buffer_prototype_accessor_name(key) {
		reference_getter := array_buffer_prototype_getter(key)
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if shared_array_buffer_prototype_is_reference(prototype)
		&& is_shared_array_buffer_prototype_accessor_name(key) {
		reference_getter := shared_array_buffer_prototype_getter(key)
		value, updated := runtime.call_callable_value_with_this_result(reference_getter, [],
			receiver)!
		runtime.last_property_receiver_updated = true
		runtime.last_property_receiver_value = updated
		return value
	}
	if has_own_property(prototype, key) {
		return undefined_value()
	}
	return undefined_value()
}

fn virtual_prototype_data_property_value(prototype Value, key string) Value {
	if is_accessor_storage_key(key) {
		return undefined_value()
	}
	if array_buffer_prototype_is_reference(prototype) {
		return array_buffer_prototype_reference_property_value(prototype, key)
	}
	if shared_array_buffer_prototype_is_reference(prototype) {
		return shared_array_buffer_prototype_reference_property_value(prototype, key)
	}
	if data_view_prototype_is_reference(prototype) {
		return data_view_prototype_reference_property_value(prototype, key)
	}
	return undefined_value()
}

fn own_data_property_value(base Value, key string) ?Value {
	if base.kind == .array && is_array_index_property_key(key) {
		index := int(key.i64())
		has_own_accessor := accessor_get_key(key) in base.hidden
			|| accessor_set_key(key) in base.hidden
		if !has_own_accessor && array_index_is_materialized(base, index) {
			return base.items[index]
		}
	}
	if key in base.fields {
		return base.fields[key]
	}
	if key in base.hidden {
		return base.hidden[key]
	}
	return none
}

fn own_accessor_getter_value(base Value, key string) ?Value {
	if function_prototype_is_reference(base) && function_prototype_restricted_accessor_name(key) {
		return restricted_function_thrower_value()
	}
	getter_key := accessor_get_key(key)
	if getter_key in base.hidden {
		return base.hidden[getter_key]
	}
	if accessor_set_key(key) in base.hidden {
		return undefined_value()
	}
	if temporal_object_is_lazy(base) && temporal_object_has_property(key) {
		return temporal_global_getter(key)
	}
	if regexp_constructor_species_key(base, key) {
		return regexp_species_getter()
	}
	if collection_constructor_species_key(base, key) {
		return collection_species_getter()
	}
	return none
}

fn (mut runtime Runtime) object_set_property_value(base Value, key string, value Value) !bool {
	own := own_property(base, key)
	if own.exists {
		if !own.accessor {
			return false
		}
		if is_callable(own.set) {
			runtime.call_callable_value(own.set, [value], base)!
			return true
		}
		return true
	}
	if prototype := runtime.live_stored_prototype(base) {
		inherited_setter := object_property_lookup(prototype, accessor_set_key(key))
		if is_callable(inherited_setter) {
			runtime.call_callable_value(inherited_setter, [value], base)!
			return true
		}
		inherited_getter := object_property_lookup(prototype, accessor_get_key(key))
		if inherited_getter.kind != .undefined {
			return true
		}
	}
	if virtual_getter_only_accessor_property(base, key) {
		return true
	}
	return false
}

fn (mut runtime Runtime) object_set_property_value_with_receiver(base Value, key string, value Value, receiver Value) !bool {
	own := own_property(base, key)
	if own.exists {
		if !own.accessor {
			return false
		}
		if is_callable(own.set) {
			runtime.call_callable_value(own.set, [value], receiver)!
			return true
		}
		return true
	}
	if prototype := runtime.live_stored_prototype(base) {
		inherited_setter := object_property_lookup(prototype, accessor_set_key(key))
		if is_callable(inherited_setter) {
			runtime.call_callable_value(inherited_setter, [value], receiver)!
			return true
		}
		inherited_getter := object_property_lookup(prototype, accessor_get_key(key))
		if inherited_getter.kind != .undefined {
			return true
		}
	}
	if virtual_getter_only_accessor_property(base, key) {
		return true
	}
	return false
}
