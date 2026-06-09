module veloscript_core

fn (mut runtime Runtime) to_property_descriptor_object(descriptor Value) !Value {
	if !is_ecmascript_object_value(descriptor) {
		return runtime.throw_type_error('Property description must be an object')
	}
	mut fields := map[string]Value{}
	mut has_accessor := false
	mut has_data := false
	for key in ['enumerable', 'configurable', 'value', 'writable', 'get', 'set'] {
		if !runtime.has_property_runtime(descriptor, key)! {
			continue
		}
		value := runtime.object_get_property_value(descriptor, key)!
		if runtime.throwing {
			return undefined_value()
		}
		match key {
			'enumerable', 'configurable', 'writable' {
				fields[key] = bool_value(value.truthy())
				if key == 'writable' {
					has_data = true
				}
			}
			'value' {
				fields[key] = value
				has_data = true
			}
			'get', 'set' {
				if value.kind != .undefined && !is_callable(value) {
					return runtime.throw_type_error('${key} must be callable')
				}
				fields[key] = value
				has_accessor = true
			}
			else {}
		}
	}
	if has_accessor && has_data {
		return runtime.throw_type_error('Invalid property descriptor')
	}
	return object_value(fields)
}

fn (mut runtime Runtime) object_define_properties_values_runtime(values []Value) !Value {
	if values.len < 2 {
		return error('Object.defineProperties requires target and descriptors')
	}
	mut result := runtime.live_global_object_value(values[0])
	if result.kind !in [.object, .func, .native_func, .array, .regexp, .set, .map, .promise] {
		return runtime.throw_type_error('Object.defineProperties target is not object coercible')
	}
	descriptors := values[1]
	if !is_ecmascript_object_value(descriptors) {
		return runtime.throw_type_error('Object.defineProperties descriptors must be an object')
	}
	for key in runtime.object_key_names(descriptors)! {
		descriptor := runtime.object_get_property_value(descriptors, key)!
		if runtime.throwing {
			return undefined_value()
		}
		outcome := runtime.object_define_property_values_runtime([], [result, string_value(key),
			descriptor], true)!
		if runtime.throwing {
			return undefined_value()
		}
		result = outcome.value
	}
	return result
}
