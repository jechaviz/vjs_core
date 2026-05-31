module veloscript_core

struct OwnProperty {
	exists       bool
	value        Value
	get          Value
	set          Value
	writable     bool
	enumerable   bool
	configurable bool
	accessor     bool
}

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

fn descriptor_value(descriptor Value, key string) Value {
	return descriptor.fields[key] or { descriptor.hidden[key] or { undefined_value() } }
}

fn object_own_property_descriptor_flags(base Value) (bool, bool) {
	return !base.frozen, !(base.sealed || base.frozen)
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
		}
		.func, .native_func {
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
			keys = ordered_property_keys(base, sorted_property_keys(keys))
		}
		.array, .str {
			keys << 'length'
		}
		else {}
	}

	return keys
}
