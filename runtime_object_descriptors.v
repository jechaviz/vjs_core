module veloscript_core

fn own_property(base Value, key string) OwnProperty {
	match base.kind {
		.object, .promise, .date, .set, .map {
			writable, configurable := object_own_property_descriptor_flags(base)
			getter := base.hidden[accessor_get_key(key)] or { undefined_value() }
			setter := base.hidden[accessor_set_key(key)] or { undefined_value() }
			if stored_accessor_property_exists(base, key) {
				return OwnProperty{
					exists:       true
					get:          getter
					set:          setter
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, configurable)
					accessor:     true
				}
			}
			if key in base.fields {
				return OwnProperty{
					exists:       true
					value:        base.fields[key]
					writable:     writable && property_descriptor_writable(base, key)
					enumerable:   true
					configurable: property_descriptor_configurable(base, key, configurable)
				}
			}
			if key in base.hidden {
				return OwnProperty{
					exists:       true
					value:        base.hidden[key]
					writable:     writable && property_descriptor_writable(base, key)
					configurable: property_descriptor_configurable(base, key, configurable)
				}
			}
			string_virtual_property := string_object_virtual_own_property(base, key)
			if string_virtual_property.exists {
				return string_virtual_property
			}
			global_property := global_object_lazy_own_property(base, key)
			if global_property.exists {
				return global_property
			}
			if temporal_object_is_lazy(base) && temporal_object_has_property(key) {
				return OwnProperty{
					exists:       true
					get:          temporal_global_getter(key)
					set:          undefined_value()
					configurable: true
					accessor:     true
				}
			}
			if temporal_duration_prototype_is_reference(base) {
				if key in temporal_duration_prototype_accessor_names() {
					return OwnProperty{
						exists:       true
						get:          temporal_duration_prototype_getter(key)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				value := temporal_duration_prototype_reference_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			lazy_static_property := lazy_static_object_own_property(base, key)
			if lazy_static_property.exists {
				return lazy_static_property
			}
			lazy_reference_property := lazy_reference_object_own_property(base, key)
			if lazy_reference_property.exists {
				return lazy_reference_property
			}
			if typed_array_prototype_is_reference(base) {
				if key in ['buffer', 'byteLength', 'byteOffset'] {
					return OwnProperty{
						exists:       true
						get:          typed_array_prototype_getter(key)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				value := typed_array_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			typed_array_intrinsic_property :=
				typed_array_intrinsic_prototype_own_property(base, key)
			if typed_array_intrinsic_property.exists {
				return typed_array_intrinsic_property
			}
			if iterator_prototype_is_reference(base) {
				if key == 'constructor' || key == property_key(symbol_to_string_tag_value()) {
					return OwnProperty{
						exists:       true
						get:          iterator_prototype_reference_property_value(base,
							accessor_get_key(key))
						set:          iterator_prototype_reference_property_value(base,
							accessor_set_key(key))
						configurable: true
						accessor:     true
					}
				}
				value := iterator_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if weak_collection_prototype_is_reference(base) {
				value := weak_collection_prototype_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     key != property_key(symbol_to_string_tag_value())
						configurable: true
					}
				}
			}
			if weak_ref_prototype_is_reference(base) {
				value := weak_ref_prototype_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if data_view_prototype_is_reference(base) && !lazy_own_property_deleted(base, key) {
				if is_data_view_accessor_name(key) {
					return OwnProperty{
						exists:       true
						get:          data_view_prototype_getter(key)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				value := data_view_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if error_prototype_is_reference(base) {
				return error_prototype_own_property(base, key)
			}
			if disposable_stack_prototype_is_reference(base) {
				if key == 'disposed' {
					return OwnProperty{
						exists:       true
						get:          disposable_stack_accessor_getter(base.text)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				if key == property_key(symbol_to_string_tag_value()) {
					return OwnProperty{
						exists:       true
						value:        string_value(base.text)
						writable:     false
						configurable: true
					}
				}
				value := disposable_stack_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if array_buffer_prototype_is_reference(base) && !lazy_own_property_deleted(base, key) {
				if is_array_buffer_prototype_accessor_name(key) {
					return OwnProperty{
						exists:       true
						get:          array_buffer_prototype_getter(key)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				value := array_buffer_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     key != property_key(symbol_to_string_tag_value())
						configurable: true
					}
				}
			}
			if shared_array_buffer_prototype_is_reference(base)
				&& !lazy_own_property_deleted(base, key) {
				if is_shared_array_buffer_prototype_accessor_name(key) {
					return OwnProperty{
						exists:       true
						get:          shared_array_buffer_prototype_getter(key)
						set:          undefined_value()
						configurable: true
						accessor:     true
					}
				}
				value := shared_array_buffer_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     key != property_key(symbol_to_string_tag_value())
						configurable: true
					}
				}
			}
		}
		.func, .native_func {
			restricted_property := function_restricted_accessor_own_property(base, key)
			if restricted_property.exists {
				return restricted_property
			}
			function_metadata := function_lazy_metadata_property_value(base, key)
			if function_metadata.kind != .undefined {
				return OwnProperty{
					exists:       true
					value:        function_metadata
					writable:     false
					configurable: property_descriptor_configurable(base, key, true)
				}
			}
			user_prototype := user_function_virtual_prototype_own_property(base, key)
			if user_prototype.exists {
				return user_prototype
			}
			if typed_array_constructor_species_key(base, key) {
				return OwnProperty{
					exists:       true
					get:          typed_array_species_getter()
					set:          undefined_value()
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if array_buffer_constructor_species_key(base, key) {
				return OwnProperty{
					exists:       true
					get:          array_buffer_species_getter()
					set:          undefined_value()
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if regexp_constructor_species_key(base, key) {
				return OwnProperty{
					exists:       true
					get:          regexp_species_getter()
					set:          undefined_value()
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if collection_constructor_species_key(base, key) {
				return OwnProperty{
					exists:       true
					get:          collection_species_getter()
					set:          undefined_value()
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if is_typed_array_native(base.text) {
				value := typed_array_constructor_static_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			getter := base.hidden[accessor_get_key(key)] or { undefined_value() }
			setter := base.hidden[accessor_set_key(key)] or { undefined_value() }
			if stored_accessor_property_exists(base, key) {
				return OwnProperty{
					exists:       true
					get:          getter
					set:          setter
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if key in base.fields {
				return OwnProperty{
					exists:       true
					value:        base.fields[key]
					writable:     function_metadata_writable(base, key)
						&& property_descriptor_writable(base, key)
					enumerable:   true
					configurable: property_descriptor_configurable(base, key, true)
				}
			}
			if key in base.hidden {
				return OwnProperty{
					exists:       true
					value:        base.hidden[key]
					writable:     function_metadata_writable(base, key)
						&& property_descriptor_writable(base, key)
					configurable: property_descriptor_configurable(base, key, true)
				}
			}
			constructor_property := lazy_constructor_static_own_property(base, key)
			if constructor_property.exists {
				return constructor_property
			}
			if regexp_constructor_is_lazy(base) {
				if key in regexp_annex_b_accessor_names() {
					return OwnProperty{
						exists:       true
						get:          regexp_annex_b_accessor_function(regexp_annex_b_get_prefix,
							key)
						set:          if key == 'input' || key == '$_' {
							regexp_annex_b_accessor_function(regexp_annex_b_set_prefix, key)
						} else {
							undefined_value()
						}
						configurable: true
						accessor:     true
					}
				}
				value := regexp_constructor_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
		}
		.regexp {
			return regexp_property_descriptor(base, key)
		}
		.array {
			if key == 'length' {
				return OwnProperty{
					exists:       true
					value:        number_value(array_logical_length_number(base))
					writable:     property_descriptor_writable(base, 'length')
					configurable: false
				}
			}
			if array_index_exists(base, key) {
				return OwnProperty{
					exists:       true
					value:        object_property_value(base, key)
					writable:     true
					enumerable:   true
					configurable: true
				}
			}
			getter := base.hidden[accessor_get_key(key)] or { undefined_value() }
			setter := base.hidden[accessor_set_key(key)] or { undefined_value() }
			if stored_accessor_property_exists(base, key) {
				return OwnProperty{
					exists:       true
					get:          getter
					set:          setter
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
					accessor:     true
				}
			}
			if key in base.fields {
				return OwnProperty{
					exists:       true
					value:        base.fields[key]
					writable:     property_descriptor_writable(base, key)
					enumerable:   true
					configurable: property_descriptor_configurable(base, key, true)
				}
			}
			if key in base.hidden {
				return OwnProperty{
					exists:       true
					value:        base.hidden[key]
					writable:     property_descriptor_writable(base, key)
					enumerable:   property_descriptor_enumerable(base, key, false)
					configurable: property_descriptor_configurable(base, key, true)
				}
			}
			array_prototype_property := array_prototype_reference_own_property(base, key)
			if array_prototype_property.exists {
				return array_prototype_property
			}
			constructor_property := lazy_constructor_static_own_property(base, key)
			if constructor_property.exists {
				return constructor_property
			}
		}
		.str {
			if key == 'length' {
				return OwnProperty{
					exists:       true
					value:        number_value(base.text.len)
					writable:     true
					configurable: true
				}
			}
			if string_index_exists(base, key) {
				return OwnProperty{
					exists:       true
					value:        object_property_value(base, key)
					writable:     true
					enumerable:   true
					configurable: true
				}
			}
		}
		else {}
	}

	return OwnProperty{}
}

fn own_property_names(base Value) ![]string {
	mut keys := object_key_names(base)!
	match base.kind {
		.object, .func, .native_func, .regexp, .date, .set, .map, .promise {
			mut index := property_key_index_for(keys)
			if base.kind == .regexp {
				append_unique_property_key(mut keys, 'lastIndex', mut index)
			}
			for key, _ in base.hidden {
				if is_internal_storage_key(key) {
					continue
				}
				if is_accessor_storage_key(key) {
					visible := accessor_visible_key(key)
					if !is_symbol_property_key(visible) {
						append_unique_property_key(mut keys, visible, mut index)
					}
					continue
				}
				if !is_symbol_property_key(key) {
					append_unique_property_key(mut keys, key, mut index)
				}
			}
			append_lazy_own_property_names(base, mut keys)
			keys = ordered_property_keys(base, sorted_property_keys(keys))
		}
		.array, .str {
			keys << 'length'
		}
		else {}
	}

	return keys
}
