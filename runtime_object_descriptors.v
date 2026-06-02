module veloscript_core

fn (mut runtime Runtime) object_has_own_static(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len >= 1 && values[0].kind == .proxy {
		key := if values.len > 1 { values[1] } else { undefined_value() }
		descriptor := runtime.proxy_get_own_property_descriptor(values[0], property_key(key))!
		return bool_value(descriptor.kind != .undefined)
	}
	return object_has_own_static_values(values)
}

fn (mut runtime Runtime) object_get_own_property_descriptor(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len >= 2 && values[0].kind == .proxy {
		return runtime.proxy_get_own_property_descriptor(values[0], property_key(values[1]))!
	}
	if values.len >= 2 && is_typed_array_value(values[0]) {
		property := runtime.typed_array_own_property(values[0], property_key(values[1]))!
		return own_property_descriptor_value(property)
	}
	if values.len >= 2 {
		if property := runtime.global_object_own_property(values[0], property_key(values[1])) {
			return own_property_descriptor_value(property)
		}
	}
	return object_get_own_property_descriptor_values(values)
}

fn (mut runtime Runtime) object_get_own_property_names(args []Expr) !Value {
	return object_get_own_property_names_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_get_own_property_symbols(args []Expr) !Value {
	return object_get_own_property_symbols_values(runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) object_define_property(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if values.len >= 3 && values[0].kind == .proxy {
		if !runtime.proxy_define_property(values[0], property_key(values[1]), values[2])! {
			return error('Proxy defineProperty trap returned false')
		}
		return values[0]
	}
	outcome := runtime.object_define_property_values_runtime(args, values, true)!
	if runtime.throwing {
		return undefined_value()
	}
	result := outcome.value
	runtime.sync_global_defined_property(values[0], values[1], values[2], result)
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	} else if args[0].kind in [.member, .index] {
		runtime.assign(args[0], result)!
	}
	return result
}

fn (mut runtime Runtime) object_define_properties(args []Expr) !Value {
	result := object_define_properties_values(runtime.eval_argument_values(args)!)!
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	} else if args[0].kind in [.member, .index] {
		runtime.assign(args[0], result)!
	}
	return result
}

fn own_property(base Value, key string) OwnProperty {
	match base.kind {
		.object, .promise {
			writable, configurable := object_own_property_descriptor_flags(base)
			getter := base.hidden[accessor_get_key(key)] or { undefined_value() }
			setter := base.hidden[accessor_set_key(key)] or { undefined_value() }
			if getter.kind != .undefined || setter.kind != .undefined {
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
			if data_view_prototype_is_reference(base) {
				if key in data_view_accessor_names() {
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
				value := error_prototype_reference_property_value(base, key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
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
			if array_buffer_prototype_is_reference(base) {
				if key in array_buffer_prototype_accessor_names() {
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
			if shared_array_buffer_prototype_is_reference(base) {
				if key in shared_array_buffer_prototype_accessor_names() {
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
			function_metadata := function_lazy_metadata_property_value(base, key)
			if function_metadata.kind != .undefined {
				return OwnProperty{
					exists:       true
					value:        function_metadata
					writable:     false
					configurable: property_descriptor_configurable(base, key, true)
				}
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
			if getter.kind != .undefined || setter.kind != .undefined {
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
			if promise_constructor_is_lazy(base) {
				value := promise_constructor_static_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if array_constructor_is_lazy(base) {
				value := array_constructor_static_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if object_constructor_is_lazy(base) {
				value := object_constructor_static_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if number_constructor_is_lazy(base) {
				value := number_constructor_static_property_value(key)
				if value.kind != .undefined {
					return OwnProperty{
						exists:       true
						value:        value
						writable:     true
						configurable: true
					}
				}
			}
			if regexp_constructor_is_lazy(base) {
				if key in regexp_legacy_accessor_names() {
					return OwnProperty{
						exists:       true
						get:          regexp_legacy_accessor_function(regexp_legacy_get_prefix, key)
						set:          if key == 'input' || key == '$_' {
							regexp_legacy_accessor_function(regexp_legacy_set_prefix, key)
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
			if symbol_constructor_is_lazy(base) {
				value := symbol_constructor_static_property_value(key)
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
			if getter.kind != .undefined || setter.kind != .undefined {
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
			if promise_constructor_is_lazy(base) {
				value := promise_constructor_static_property_value(key)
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
		.object, .func, .native_func, .regexp, .promise {
			if base.kind == .regexp && 'lastIndex' !in keys {
				keys << 'lastIndex'
			}
			for key in base.hidden.keys() {
				if is_internal_storage_key(key) {
					continue
				}
				if is_accessor_storage_key(key) {
					visible := accessor_visible_key(key)
					if !is_symbol_property_key(visible) && visible !in keys {
						keys << visible
					}
					continue
				}
				if !is_symbol_property_key(key) && key !in keys {
					keys << key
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
