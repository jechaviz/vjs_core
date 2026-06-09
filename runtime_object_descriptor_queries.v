module veloscript_core

fn (mut runtime Runtime) object_has_own_static(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return runtime.object_has_own_static_values_runtime(values)
}

fn (mut runtime Runtime) object_has_own_static_values_runtime(values []Value) !Value {
	if values.len >= 1 && values[0].kind == .proxy {
		key := if values.len > 1 { values[1] } else { undefined_value() }
		descriptor := runtime.proxy_get_own_property_descriptor(values[0], property_key(key))!
		return bool_value(descriptor.kind != .undefined)
	}
	if values.len >= 2 {
		if is_runtime_global_object(values[0]) {
			return bool_value(runtime.global_object_own_property(values[0], property_key(values[1])) != none)
		}
		if property := runtime.global_object_own_property(values[0], property_key(values[1])) {
			return bool_value(property.exists)
		}
	}
	return object_has_own_static_values(values)
}

fn (mut runtime Runtime) object_get_own_property_descriptor(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return runtime.object_get_own_property_descriptor_values_runtime(values)
}

fn (mut runtime Runtime) object_get_own_property_descriptor_values_runtime(values []Value) !Value {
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
	values := runtime.eval_argument_values(args)!
	return runtime.object_get_own_property_names_values_runtime(values)
}

fn (mut runtime Runtime) object_get_own_property_names_values_runtime(values []Value) !Value {
	if values.len > 0 {
		base := runtime.live_global_object_value(values[0])
		if is_compact_global_object_reference(values[0]) {
			return string_array_value_owned(own_property_names(base)!)
		}
	}
	return object_get_own_property_names_values(values)
}

fn (mut runtime Runtime) object_get_own_property_symbols(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return runtime.object_get_own_property_symbols_values_runtime(values)
}

fn (mut runtime Runtime) object_get_own_property_symbols_values_runtime(values []Value) !Value {
	if values.len > 0 {
		base := runtime.live_global_object_value(values[0])
		if is_compact_global_object_reference(values[0]) {
			return array_value(own_property_symbols(base)!)
		}
	}
	return object_get_own_property_symbols_values(values)
}

fn (mut runtime Runtime) object_get_own_property_descriptors_values_runtime(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getOwnPropertyDescriptors')!
	mut descriptors := map[string]Value{}
	for key in own_property_names(runtime.live_global_object_value(base))! {
		descriptor := runtime.object_get_own_property_descriptor_values_runtime([base,
			string_value(key)])!
		if descriptor.kind != .undefined {
			descriptors[key] = descriptor
		}
	}
	for symbol in own_property_symbols(runtime.live_global_object_value(base))! {
		key := property_key(symbol)
		descriptor := runtime.object_get_own_property_descriptor_values_runtime([base, symbol])!
		if descriptor.kind != .undefined {
			descriptors[key] = descriptor
		}
	}
	return object_value(descriptors)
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
	values := runtime.eval_argument_values(args)!
	result := runtime.object_define_properties_values_runtime(values)!
	if runtime.throwing {
		return undefined_value()
	}
	if args[0].kind == .identifier {
		runtime.assign_name(args[0].value, result)
	} else if args[0].kind in [.member, .index] {
		runtime.assign(args[0], result)!
	}
	return result
}
