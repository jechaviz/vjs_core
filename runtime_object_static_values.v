module veloscript_core

fn first_object_static_arg(values []Value, name string) !Value {
	if values.len == 0 {
		return error('${name} requires an argument')
	}
	return values[0]
}

fn object_constructor_value(value Value) Value {
	return match value.kind {
		.undefined, .null { object_value({}) }
		.object, .array, .func, .native_func, .date, .regexp, .promise, .set, .map { value }
		else { object_value({}) }
	}
}

fn object_assign_values(values []Value) !Value {
	if values.len == 0 {
		return error('Object.assign requires a target')
	}
	target := values[0]
	if target.kind != .object {
		return error('Object.assign target is not object coercible')
	}
	mut fields := target.fields.clone()
	for source in values[1..] {
		if source.kind == .undefined || source.kind == .null {
			continue
		}
		if source.kind != .object && source.kind != .array && source.kind != .str {
			return error('Object.assign source is not object coercible')
		}
		for key in object_key_names(source)! {
			fields[key] = object_property_value(source, key)
		}
	}
	return object_value_preserve_prototype(fields, target.hidden, target)
}

fn object_has_own_static_values(values []Value) Value {
	if values.len < 2 {
		return bool_value(false)
	}
	return bool_value(has_own_property(values[0], values[1].display()))
}

fn object_get_own_property_descriptor_values(values []Value) Value {
	if values.len < 2 {
		return undefined_value()
	}
	property := own_property(values[0], values[1].display())
	if !property.exists {
		return undefined_value()
	}
	return object_value({
		'value':        property.value
		'writable':     bool_value(true)
		'enumerable':   bool_value(property.enumerable)
		'configurable': bool_value(true)
	})
}

fn object_get_own_property_descriptors_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getOwnPropertyDescriptors')!
	mut descriptors := map[string]Value{}
	for key in own_property_names(base)! {
		descriptor := object_get_own_property_descriptor_values([base, string_value(key)])
		if descriptor.kind != .undefined {
			descriptors[key] = descriptor
		}
	}
	return object_value(descriptors)
}

fn object_get_own_property_names_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getOwnPropertyNames')!
	return array_value(own_property_names(base)!.map(string_value(it)))
}

fn object_define_property_values(values []Value) !Value {
	if values.len < 3 {
		return error('Object.defineProperty requires target, key, and descriptor')
	}
	target := values[0]
	if target.kind != .object {
		return error('Object.defineProperty target is not object coercible')
	}
	descriptor := values[2]
	if descriptor.kind != .object {
		return error('Object.defineProperty descriptor must be an object')
	}
	key := values[1].display()
	value := descriptor_value(descriptor, 'value')
	enumerable := descriptor_value(descriptor, 'enumerable').truthy()
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	if enumerable {
		fields[key] = value
		hidden.delete(key)
	} else {
		hidden[key] = value
		fields.delete(key)
	}
	return object_value_preserve_prototype(fields, hidden, target)
}

fn object_define_properties_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.defineProperties requires target and descriptors')
	}
	target := values[0]
	descriptors := values[1]
	if target.kind != .object {
		return error('Object.defineProperties target is not object coercible')
	}
	if descriptors.kind != .object {
		return error('Object.defineProperties descriptors must be an object')
	}
	mut result := target
	for key in object_key_names(descriptors)! {
		descriptor := object_property_value(descriptors, key)
		result = object_define_property_values([result, string_value(key), descriptor])!
	}
	return result
}

fn object_create_values(values []Value) !Value {
	prototype := if values.len > 0 { values[0] } else { null_value() }
	if prototype.kind == .null {
		return object_value({})
	}
	if prototype.kind != .object {
		return error('Object.create prototype must be object or null')
	}
	return object_value_with_prototype({}, {}, prototype, '')
}

fn object_get_prototype_of_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getPrototypeOf')!
	if base.kind != .object {
		return error('Object.getPrototypeOf target is not object coercible')
	}
	return object_prototype_value(base)
}

fn object_set_prototype_of_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.setPrototypeOf requires target and prototype')
	}
	target := values[0]
	prototype := values[1]
	if target.kind != .object {
		return error('Object.setPrototypeOf target is not object coercible')
	}
	if prototype.kind != .object && prototype.kind != .null {
		return error('Object.setPrototypeOf prototype must be object or null')
	}
	if prototype.kind == .null {
		return object_value_with_hidden(target.fields, target.hidden, target.text)
	}
	return object_value_with_prototype(target.fields, target.hidden, prototype, target.text)
}
