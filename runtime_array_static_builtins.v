module veloscript_core

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	if name == 'from' {
		return runtime.array_from_args(args, undefined_value())
	}
	return runtime.call_array_static_values(name, runtime.eval_argument_values(args)!)
}

fn is_array_static_name(name string) bool {
	return match name {
		'from', 'fromAsync', 'isArray', 'of' { true }
		else { false }
	}
}

fn (mut runtime Runtime) call_array_static_values(name string, values []Value) !Value {
	return runtime.call_array_static_values_with_this(name, values, undefined_value())
}

fn (mut runtime Runtime) call_array_static_values_with_this(name string, values []Value, this_arg Value) !Value {
	match name {
		'from' {
			return runtime.array_from_values_with_constructor(values, this_arg)
		}
		'fromAsync' {
			return runtime.array_from_async_values_with_constructor(values, this_arg)
		}
		'of' {
			return runtime.array_from_constructed_result(values, this_arg, [
				number_value(values.len),
			])
		}
		'isArray' {
			if values.len == 0 {
				return bool_value(false)
			}
			is_array := runtime.is_ecmascript_array_value(values[0])
			if runtime.throwing {
				return undefined_value()
			}
			return bool_value(is_array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) is_ecmascript_array_value(value Value) bool {
	if value.kind == .proxy {
		if runtime.proxy_is_revoked(value) {
			runtime.throw_type_error('Proxy has been revoked')
			return false
		}
		return runtime.is_ecmascript_array_value(proxy_target(value))
	}
	return value.kind == .array && value.text != 'Arguments' && !is_typed_array_value(value)
}

fn (mut runtime Runtime) array_from_constructed_result(items []Value, constructor Value, constructor_args []Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor)
		|| reflect_same_constructor(constructor, global_native_function('Array')) {
		return runtime.array_value(items)
	}
	if constructor.kind == .func {
		base := runtime.call_user_function_values(constructor, constructor_args,
			runtime.constructor_this_value(constructor), true)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.array_from_fill_constructed(base, items)!
	}
	if constructor.kind == .native_func && constructor.text == 'Global.Object' {
		return runtime.array_from_fill_constructed(object_value_with_hidden({}, {
			'constructor': constructor
		}, ''), items)
	}
	return runtime.array_value(items)
}

fn (mut runtime Runtime) array_from_fill_constructed(base Value, items []Value) !Value {
	mut result := base
	if base.kind == .array {
		result = array_value_preserve_metadata(base, items)
		for index in 0 .. items.len {
			runtime.array_validate_created_data_property(base, index.str())!
			if runtime.throwing {
				return undefined_value()
			}
		}
		return runtime.array_set_constructed_length_or_throw(result, items.len)
	}
	for index, item in items {
		result = runtime.array_create_data_property_or_throw(result, index.str(), item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return runtime.array_set_constructed_length_or_throw(result, items.len)
}

fn (mut runtime Runtime) array_species_fill_result(base Value, items []Value) !Value {
	if base.kind == .array {
		return runtime.array_from_fill_constructed(base, items)
	}
	mut result := base
	for index, item in items {
		result = runtime.array_create_data_property_or_throw(result, index.str(), item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) array_validate_created_data_property(base Value, key string) ! {
	property := own_property(base, key)
	if !base.extensible && !property.exists {
		runtime.throw_type_error('Array species result is not extensible')
		return
	}
	if property.exists && !property.configurable {
		runtime.throw_type_error('Array species result blocks created properties')
	}
}

fn (mut runtime Runtime) array_create_data_property_or_throw(base Value, key string, value Value) !Value {
	if base.kind == .proxy {
		return runtime.array_create_proxy_data_property_or_throw(base, key, value)
	}
	runtime.array_validate_created_data_property(base, key)!
	if runtime.throwing {
		return undefined_value()
	}
	if base.kind == .array {
		updated := array_create_array_data_property(base, key, value)
		runtime.sync_array_identity_aliases(base, updated)
		return updated
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	fields[key] = value
	hidden.delete(key)
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
	return value_with_own_properties(base, fields, hidden)
}

fn array_create_array_data_property(base Value, key string, value Value) Value {
	updated := array_mutation_array_data_property(base, key, value)
	mut hidden := updated.hidden.clone()
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
	return value_with_own_properties(updated, updated.fields, hidden)
}

fn (mut runtime Runtime) array_create_proxy_data_property_or_throw(base Value, key string, value Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'defineProperty')!
	if runtime.throwing {
		return undefined_value()
	}
	if is_proxy_trap_callable(trap) {
		descriptor := array_data_property_descriptor(value)
		success := runtime.call_callable_value(trap, [
			proxy_target(base),
			string_value(key),
			descriptor,
		], undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		if !success.truthy() {
			return runtime.throw_type_error('Array species result proxy rejected created property')
		}
		return base
	}
	target := runtime.array_create_data_property_or_throw(proxy_target(base), key, value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.proxy_value_with_updated_target(base, target)
}

fn array_data_property_descriptor(value Value) Value {
	return object_value({
		'value':        value
		'writable':     bool_value(true)
		'enumerable':   bool_value(true)
		'configurable': bool_value(true)
	})
}

fn (mut runtime Runtime) array_set_constructed_length_or_throw(base Value, length int) !Value {
	return runtime.array_set_constructed_length_number_or_throw(base, f64(length))
}

fn (mut runtime Runtime) array_set_constructed_length_number_or_throw(base Value, length f64) !Value {
	if base.kind == .proxy {
		return runtime.array_set_proxy_constructed_length_number_or_throw(base, length)
	}
	if base.kind == .array {
		if !is_array_length(length) {
			return runtime.throw_js_error('RangeError', 'Invalid array length')
		}
		updated := array_value_preserve_metadata_with_length_number(base, base.items, length)
		runtime.sync_array_identity_aliases(base, updated)
		return updated
	}
	key := 'length'
	value := number_value(length)
	setter := object_property_lookup(base, accessor_set_key(key))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], base)!
		if runtime.throwing {
			return undefined_value()
		}
		return base
	}
	if object_property_lookup(base, accessor_get_key(key)).kind != .undefined {
		return runtime.throw_type_error('Array species result length is read-only')
	}
	if !object_allows_property_write(base, key) {
		return runtime.throw_type_error('Array species result length is not writable')
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	fields[key] = value
	hidden.delete(key)
	return value_with_own_properties(base, fields, hidden)
}

fn (mut runtime Runtime) array_set_proxy_constructed_length_or_throw(base Value, length int) !Value {
	return runtime.array_set_proxy_constructed_length_number_or_throw(base, f64(length))
}

fn (mut runtime Runtime) array_set_proxy_constructed_length_number_or_throw(base Value, length f64) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'set')!
	if runtime.throwing {
		return undefined_value()
	}
	if is_proxy_trap_callable(trap) {
		ok := runtime.call_callable_value(trap, [
			proxy_target(base),
			string_value('length'),
			number_value(length),
			base,
		], undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		if !ok.truthy() {
			return runtime.throw_type_error('Array species result proxy rejected length')
		}
		return base
	}
	target := runtime.array_set_constructed_length_number_or_throw(proxy_target(base), length)!
	if runtime.throwing {
		return undefined_value()
	}
	updated := runtime.proxy_value_with_updated_target(base, target)
	_ := runtime.proxy_get_own_property_descriptor(updated, 'length')!
	if runtime.throwing {
		return undefined_value()
	}
	descriptor := array_data_property_descriptor(number_value(length))
	define_trap := runtime.proxy_trap_value(handler, 'defineProperty')!
	if runtime.throwing {
		return undefined_value()
	}
	if is_proxy_trap_callable(define_trap) {
		if !runtime.proxy_define_property(updated, 'length', descriptor)! {
			return runtime.throw_type_error('Array species result proxy rejected length')
		}
		return updated
	}
	defined_target := object_define_property_values([proxy_target(updated),
		string_value('length'), descriptor])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.proxy_value_with_updated_target(updated, defined_target)
}
