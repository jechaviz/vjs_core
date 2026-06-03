module veloscript_core

fn append_lazy_own_property_names(base Value, mut keys []string) {
	append_global_builtin_property_names(base, mut keys)
	if function_lazy_metadata_key(base, 'length') {
		append_missing_property_name(mut keys, 'length')
	}
	if function_lazy_metadata_key(base, 'name') {
		append_missing_property_name(mut keys, 'name')
	}
	if user_function_virtual_prototype_key(base, 'prototype') {
		append_missing_property_name(mut keys, 'prototype')
	}
	if math_object_is_lazy(base) {
		append_missing_property_names(mut keys, math_static_method_names())
	}
	if reflect_object_is_lazy(base) {
		append_missing_property_names(mut keys, reflect_static_method_names())
	}
	if atomics_object_is_lazy(base) {
		append_missing_property_names(mut keys, atomics_static_method_names())
	}
	if json_object_is_lazy(base) {
		append_missing_property_names(mut keys, json_static_method_names())
	}
	if test262_object_is_lazy(base) {
		append_missing_property_names(mut keys, test262_object_lazy_property_names())
	}
	if temporal_object_is_lazy(base) {
		append_missing_property_names(mut keys, temporal_global_names)
	}
	append_lazy_constructor_static_property_names(base, mut keys)
	if is_typed_array_native(base.text) {
		append_missing_property_names(mut keys, typed_array_constructor_static_property_names(base))
	}
	if typed_array_prototype_is_reference(base) {
		append_missing_property_names(mut keys, typed_array_prototype_reference_property_names())
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		append_missing_property_names(mut keys,
			typed_array_intrinsic_prototype_reference_property_names())
	}
	if iterator_prototype_is_reference(base) {
		append_missing_property_names(mut keys, iterator_prototype_string_property_names())
	}
	if promise_prototype_is_reference(base) {
		append_missing_property_names(mut keys, promise_prototype_string_property_names())
	}
	if regexp_prototype_is_reference(base) {
		append_missing_property_names(mut keys, regexp_prototype_property_names())
	}
	if function_prototype_is_reference(base) {
		append_missing_property_names(mut keys, function_prototype_method_names())
	}
	if string_prototype_is_reference(base) {
		append_missing_property_names(mut keys, string_prototype_method_names())
	}
	if number_prototype_is_reference(base) {
		append_missing_property_names(mut keys, number_prototype_method_names())
	}
	if bigint_prototype_is_reference(base) {
		append_missing_property_names(mut keys, bigint_prototype_method_names())
	}
	if boolean_prototype_is_reference(base) {
		append_missing_property_names(mut keys, boolean_prototype_method_names())
	}
	if symbol_prototype_is_reference(base) {
		append_missing_property_names(mut keys, symbol_prototype_method_names())
	}
	if object_prototype_is_reference(base) {
		append_missing_property_names(mut keys, object_prototype_method_names())
		append_missing_property_name(mut keys, 'constructor')
	}
	if collection_prototype_is_reference(base) {
		append_missing_property_names(mut keys,
			collection_prototype_method_names(collection_prototype_owner(base)))
	}
	if weak_collection_prototype_is_reference(base) {
		append_missing_property_names(mut keys,
			weak_collection_prototype_method_names(weak_collection_prototype_owner(base)))
	}
	if weak_ref_prototype_is_reference(base) {
		append_missing_property_names(mut keys,
			weak_ref_prototype_method_names(weak_ref_prototype_owner(base)))
	}
	if temporal_zoned_date_time_prototype_is_reference(base) {
		append_missing_property_names(mut keys, temporal_zoned_date_time_prototype_method_names())
		append_missing_property_names(mut keys, temporal_zoned_date_time_accessor_names())
		append_missing_property_name(mut keys, 'calendarId')
		append_missing_property_name(mut keys, 'timeZoneId')
	}
	if array_buffer_prototype_is_reference(base) {
		append_missing_property_names(mut keys, array_buffer_prototype_accessor_names())
		append_missing_property_names(mut keys, array_buffer_prototype_method_names())
	}
	if shared_array_buffer_prototype_is_reference(base) {
		append_missing_property_names(mut keys, shared_array_buffer_prototype_accessor_names())
		append_missing_property_names(mut keys, shared_array_buffer_prototype_method_names())
	}
	if data_view_prototype_is_reference(base) {
		append_missing_property_names(mut keys, data_view_accessor_names())
		append_missing_property_names(mut keys, data_view_method_names())
	}
	if temporal_duration_prototype_is_reference(base) {
		append_missing_property_names(mut keys, temporal_duration_prototype_accessor_names())
		append_missing_property_names(mut keys, temporal_duration_prototype_method_names())
	}
	if error_prototype_is_reference(base) {
		append_missing_property_names(mut keys, ['constructor', 'message', 'name', 'toString'])
	}
	if disposable_stack_prototype_is_reference(base) {
		append_missing_property_names(mut keys, ['adopt', 'defer', 'move', 'use', 'disposed'])
		dispose_name := if base.text == 'AsyncDisposableStack' {
			'disposeAsync'
		} else {
			'dispose'
		}
		append_missing_property_name(mut keys, dispose_name)
	}
}

fn append_lazy_own_property_symbols(base Value, mut keys []string) {
	species_key := symbol_species_property_key
	if lazy_visible_own_property_key(base, species_key) {
		append_missing_property_name(mut keys, species_key)
	}
	to_string_tag_key := property_key(symbol_to_string_tag_value())
	if array_buffer_prototype_is_reference(base) || shared_array_buffer_prototype_is_reference(base)
		|| data_view_prototype_is_reference(base) {
		append_missing_property_name(mut keys, to_string_tag_key)
	}
	if iterator_prototype_is_reference(base) {
		append_missing_property_names(mut keys, [
			property_key(symbol_iterator_value()),
			property_key(symbol_dispose_value()),
			to_string_tag_key,
		])
	}
	if typed_array_intrinsic_prototype_is_reference(base) {
		append_missing_property_names(mut keys, [
			property_key(symbol_iterator_value()),
			to_string_tag_key,
		])
	}
	if promise_prototype_is_reference(base) {
		append_missing_property_name(mut keys, to_string_tag_key)
	}
	if collection_prototype_is_reference(base) {
		append_missing_property_name(mut keys, to_string_tag_key)
	}
	if weak_collection_prototype_is_reference(base) {
		append_missing_property_name(mut keys, to_string_tag_key)
	}
	if date_prototype_is_reference(base) {
		append_missing_property_name(mut keys, date_symbol_to_primitive_key())
	}
}

fn lazy_visible_own_property_key(base Value, key string) bool {
	return typed_array_constructor_species_key(base, key)
		|| array_buffer_constructor_species_key(base, key)
}

fn lazy_virtual_own_property_key(base Value, key string) bool {
	return typed_array_constructor_virtual_species_key(base, key)
		|| array_buffer_constructor_virtual_species_key(base, key)
		|| function_virtual_metadata_key(base, key)
		|| user_function_virtual_prototype_key(base, key)
		|| global_object_lazy_builtin_property_exists(base, key)
		|| lazy_constructor_static_has_property(base, key)
		|| lazy_reference_object_has_property(base, key)
}

fn append_missing_property_names(mut keys []string, names []string) {
	for key in names {
		append_missing_property_name(mut keys, key)
	}
}

fn append_missing_property_name(mut keys []string, key string) {
	if key !in keys {
		keys << key
	}
}
