module veloscript_core

fn append_lazy_own_property_names(base Value, mut keys []string) {
	mut index := property_key_index_for(keys)
	append_global_builtin_property_names_indexed(base, mut keys, mut index)
	if function_lazy_metadata_key(base, 'length') {
		append_unique_property_key(mut keys, 'length', mut index)
	}
	if function_lazy_metadata_key(base, 'name') {
		append_unique_property_key(mut keys, 'name', mut index)
	}
	if user_function_virtual_prototype_key(base, 'prototype') {
		append_unique_property_key(mut keys, 'prototype', mut index)
	}
	if math_object_is_lazy(base) {
		append_unique_property_keys(mut keys, math_static_method_names(), mut index)
	}
	if reflect_object_is_lazy(base) {
		append_unique_property_keys(mut keys, reflect_static_method_names(), mut index)
	}
	if atomics_object_is_lazy(base) {
		append_unique_property_keys(mut keys, atomics_static_method_names(), mut index)
	}
	if json_object_is_lazy(base) {
		append_unique_property_keys(mut keys, json_static_method_names(), mut index)
	}
	if test262_object_is_lazy(base) {
		append_unique_property_keys(mut keys, test262_object_lazy_property_names(), mut index)
	}
	if temporal_object_is_lazy(base) {
		append_unique_property_keys(mut keys, temporal_global_names, mut index)
	}
	append_lazy_constructor_static_property_names_indexed(base, mut keys, mut index)
	if is_typed_array_native(base.text) {
		append_unique_property_keys(mut keys, typed_array_constructor_static_property_names(base), mut
			index)
	}
	if typed_array_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, typed_array_prototype_reference_property_names(), mut
			index)
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		append_unique_property_keys(mut keys,
			typed_array_intrinsic_prototype_reference_property_names(), mut index)
	}
	if iterator_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, iterator_prototype_string_property_names(), mut index)
	}
	if promise_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, promise_prototype_string_property_names(), mut index)
	}
	if regexp_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, regexp_prototype_property_names(), mut index)
	}
	if function_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, function_prototype_method_names(), mut index)
	}
	if string_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, string_prototype_method_names(), mut index)
	}
	if number_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, number_prototype_method_names(), mut index)
	}
	if bigint_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, bigint_prototype_method_names(), mut index)
	}
	if boolean_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, boolean_prototype_method_names(), mut index)
	}
	if symbol_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, symbol_prototype_method_names(), mut index)
	}
	if object_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, object_prototype_method_names(), mut index)
		append_unique_property_key(mut keys, 'constructor', mut index)
	}
	if collection_prototype_is_reference(base) {
		append_unique_property_keys(mut keys,
			collection_prototype_method_names(collection_prototype_owner(base)), mut index)
	}
	if weak_collection_prototype_is_reference(base) {
		append_unique_property_keys(mut keys,
			weak_collection_prototype_method_names(weak_collection_prototype_owner(base)), mut
			index)
	}
	if weak_ref_prototype_is_reference(base) {
		append_unique_property_keys(mut keys,
			weak_ref_prototype_method_names(weak_ref_prototype_owner(base)), mut index)
	}
	if temporal_zoned_date_time_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, temporal_zoned_date_time_prototype_method_names(), mut
			index)
		append_unique_property_keys(mut keys, temporal_zoned_date_time_accessor_names(), mut index)
		append_unique_property_key(mut keys, 'calendarId', mut index)
		append_unique_property_key(mut keys, 'timeZoneId', mut index)
	}
	if array_buffer_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, array_buffer_prototype_accessor_names(), mut index)
		append_unique_property_keys(mut keys, array_buffer_prototype_method_names(), mut index)
	}
	if shared_array_buffer_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, shared_array_buffer_prototype_accessor_names(), mut
			index)
		append_unique_property_keys(mut keys, shared_array_buffer_prototype_method_names(), mut
			index)
	}
	if data_view_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, data_view_accessor_names(), mut index)
		append_unique_property_keys(mut keys, data_view_method_names(), mut index)
	}
	if temporal_duration_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, temporal_duration_prototype_accessor_names(), mut
			index)
		append_unique_property_keys(mut keys, temporal_duration_prototype_method_names(), mut index)
	}
	if error_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, ['constructor', 'message', 'name', 'toString'], mut
			index)
	}
	if disposable_stack_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, ['constructor', 'adopt', 'defer', 'move', 'use',
			'disposed'], mut index)
		dispose_name := if base.text == 'AsyncDisposableStack' {
			'disposeAsync'
		} else {
			'dispose'
		}
		append_unique_property_key(mut keys, dispose_name, mut index)
	}
}

fn append_lazy_own_property_symbols(base Value, mut keys []string) {
	mut index := property_key_index_for(keys)
	species_key := symbol_species_property_key
	if lazy_visible_own_property_key(base, species_key) {
		append_unique_property_key(mut keys, species_key, mut index)
	}
	to_string_tag_key := property_key(symbol_to_string_tag_value())
	if array_buffer_prototype_is_reference(base) || shared_array_buffer_prototype_is_reference(base)
		|| data_view_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
	}
	if iterator_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, [
			property_key(symbol_iterator_value()),
			property_key(symbol_dispose_value()),
			to_string_tag_key,
		], mut index)
	}
	if regexp_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, regexp_prototype_symbol_property_names(), mut index)
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		append_unique_property_keys(mut keys, [
			property_key(symbol_iterator_value()),
			to_string_tag_key,
		], mut index)
	}
	if promise_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
	}
	if function_prototype_is_reference(base)
		&& !lazy_own_property_deleted(base, function_symbol_has_instance_key()) {
		append_unique_property_key(mut keys, function_symbol_has_instance_key(), mut index)
	}
	if bigint_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
	}
	if collection_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
	}
	if weak_collection_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
	}
	if disposable_stack_prototype_is_reference(base) {
		append_unique_property_key(mut keys, to_string_tag_key, mut index)
		if base.text == 'AsyncDisposableStack' {
			append_unique_property_key(mut keys, property_key(symbol_async_dispose_value()), mut
				index)
		} else {
			append_unique_property_key(mut keys, property_key(symbol_dispose_value()), mut index)
		}
	}
	if date_prototype_is_reference(base) {
		append_unique_property_key(mut keys, date_symbol_to_primitive_key(), mut index)
	}
	append_array_prototype_reference_symbol_keys(base, mut keys, mut index)
}

fn lazy_visible_own_property_key(base Value, key string) bool {
	return typed_array_constructor_species_key(base, key)
		|| array_buffer_constructor_species_key(base, key)
		|| regexp_constructor_species_key(base, key)
		|| collection_constructor_species_key(base, key)
}

fn lazy_virtual_own_property_key(base Value, key string) bool {
	return typed_array_constructor_virtual_species_key(base, key)
		|| array_buffer_constructor_virtual_species_key(base, key)
		|| regexp_constructor_virtual_species_key(base, key)
		|| collection_constructor_virtual_species_key(base, key)
		|| function_virtual_metadata_key(base, key)
		|| user_function_virtual_prototype_key(base, key)
		|| global_object_lazy_builtin_property_exists(base, key)
		|| lazy_constructor_static_has_property(base, key)
		|| lazy_reference_object_has_property(base, key)
		|| array_buffer_reference_has_own_property(base, key)
		|| array_prototype_reference_has_own_property(base, key)
}

fn append_missing_property_names(mut keys []string, names []string) {
	mut index := property_key_index_for(keys)
	for key in names {
		append_unique_property_key(mut keys, key, mut index)
	}
}

fn append_missing_property_name(mut keys []string, key string) {
	mut index := property_key_index_for(keys)
	append_unique_property_key(mut keys, key, mut index)
}
