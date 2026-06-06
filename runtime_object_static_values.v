module veloscript_core

fn first_object_static_arg(values []Value, name string) !Value {
	if values.len == 0 {
		return error('${name} requires an argument')
	}
	return values[0]
}

fn object_constructor_value(value Value) Value {
	return match value.kind {
		.undefined, .null {
			object_value({})
		}
		.object, .array, .func, .native_func, .date, .regexp, .promise, .proxy, .set, .map {
			value
		}
		.boolean {
			boolean_object_constructor_values([value])
		}
		.number {
			number_object_constructor_values([value])
		}
		.str {
			string_object_constructor_values([value])
		}
		.bigint {
			object_value_with_prototype({
				'value': value
			}, {}, builtin_bigint_prototype_reference(), 'BigInt')
		}
		.symbol {
			object_value_with_prototype({
				'value': value
			}, {}, builtin_symbol_prototype_reference(), 'Symbol')
		}
		else {
			object_value({})
		}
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
		for key in enumerable_symbol_property_keys(source) {
			fields[key] = object_property_value(source, key)
		}
	}
	return object_value_preserve_prototype(fields, target.hidden, target)
}

fn object_has_own_static_values(values []Value) !Value {
	if values.len == 0 || values[0].is_nullish() {
		return error('Object.hasOwn target is not object coercible')
	}
	key := if values.len > 1 { values[1] } else { undefined_value() }
	return bool_value(has_own_property(values[0], property_key(key)))
}

fn object_get_own_property_descriptor_values(values []Value) Value {
	if values.len < 2 {
		return undefined_value()
	}
	property := own_property(values[0], property_key(values[1]))
	return own_property_descriptor_value(property)
}

fn own_property_descriptor_value(property OwnProperty) Value {
	if !property.exists {
		return undefined_value()
	}
	if property.accessor {
		return object_value({
			'get':          property.get
			'set':          property.set
			'enumerable':   bool_value(property.enumerable)
			'configurable': bool_value(property.configurable)
		})
	}
	return object_value({
		'value':        property.value
		'writable':     bool_value(property.writable)
		'enumerable':   bool_value(property.enumerable)
		'configurable': bool_value(property.configurable)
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
	for symbol in own_property_symbols(base)! {
		key := property_key(symbol)
		descriptor := object_get_own_property_descriptor_values([base, symbol])
		if descriptor.kind != .undefined {
			descriptors[key] = descriptor
		}
	}
	return object_value(descriptors)
}

fn object_get_own_property_names_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getOwnPropertyNames')!
	return string_array_value_owned(own_property_names(base)!)
}

fn object_get_own_property_symbols_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getOwnPropertySymbols')!
	return array_value(own_property_symbols(base)!)
}

fn object_define_property_values(values []Value) !Value {
	if values.len < 3 {
		return error('Object.defineProperty requires target, key, and descriptor')
	}
	target := values[0]
	if target.kind !in [.object, .func, .native_func, .array, .regexp, .date, .promise] {
		return error('Object.defineProperty target is not object coercible')
	}
	descriptor := values[2]
	if descriptor.kind != .object {
		return error('Object.defineProperty descriptor must be an object')
	}
	key := property_key(values[1])
	value := descriptor_value(descriptor, 'value')
	getter := descriptor_value(descriptor, 'get')
	setter := descriptor_value(descriptor, 'set')
	is_accessor_descriptor := stored_own_property_exists(descriptor, 'get')
		|| stored_own_property_exists(descriptor, 'set')
	is_data_descriptor := stored_own_property_exists(descriptor, 'value')
		|| stored_own_property_exists(descriptor, 'writable')
	if target.kind == .array && target.text != 'Arguments' && !is_typed_array_value(target)
		&& key == 'length' && value.kind == .number {
		return array_value_preserve_metadata_with_length_number(target, target.items, value.number)
	}
	existed := own_property(target, key).exists
	if !existed && !target.extensible {
		return error('Cannot define property on non-extensible object')
	}
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	hidden.delete(lazy_deleted_key(key))
	if existed && !is_accessor_descriptor && !is_data_descriptor {
		sync_descriptor_configurable(mut hidden, descriptor, key, existed)
		sync_descriptor_enumerable(mut hidden, descriptor, key)
		return object_define_property_result(target, fields, hidden, key)
	}
	if is_accessor_descriptor {
		current := own_property(target, key)
		fields.delete(key)
		hidden.delete(key)
		hidden.delete(descriptor_writable_key(key))
		sync_descriptor_configurable_value(mut hidden, key, define_descriptor_flag(descriptor,
			current.configurable, existed, 'configurable'))
		sync_descriptor_enumerable_value(mut hidden, key, define_descriptor_flag(descriptor,
			current.enumerable, existed, 'enumerable'))
		if getter.kind != .undefined {
			hidden[accessor_get_key(key)] = getter
		} else if existed && current.accessor && current.get.kind != .undefined {
			hidden[accessor_get_key(key)] = current.get
		}
		if setter.kind != .undefined {
			hidden[accessor_set_key(key)] = setter
		} else if existed && current.accessor && current.set.kind != .undefined {
			hidden[accessor_set_key(key)] = current.set
		}
		return object_define_property_result(target, fields, hidden, key)
	}
	current := own_property(target, key)
	writable := define_descriptor_flag(descriptor, current.writable, existed, 'writable')
	enumerable := define_descriptor_flag(descriptor, current.enumerable, existed, 'enumerable')
	configurable := define_descriptor_flag(descriptor, current.configurable, existed,
		'configurable')
	stored_value := if stored_own_property_exists(descriptor, 'value') {
		value
	} else if existed && current.exists {
		current.value
	} else {
		undefined_value()
	}
	sync_descriptor_writable_value(mut hidden, key, writable)
	sync_descriptor_configurable_value(mut hidden, key, configurable)
	hidden.delete(descriptor_enumerable_key(key))
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	if enumerable {
		fields[key] = stored_value
		hidden.delete(key)
	} else {
		hidden[key] = stored_value
		fields.delete(key)
	}
	if is_typed_array_value(target) {
		append_property_order(mut hidden, key, existed)
	}
	return object_define_property_result(target, fields, hidden, key)
}

fn define_descriptor_flag(descriptor Value, current bool, existed bool, key string) bool {
	if stored_own_property_exists(descriptor, key) {
		return descriptor_value(descriptor, key).truthy()
	}
	if existed {
		return current
	}
	return false
}

fn sync_descriptor_writable_value(mut hidden map[string]Value, key string, writable bool) {
	if writable {
		hidden.delete(descriptor_writable_key(key))
		return
	}
	hidden[descriptor_writable_key(key)] = bool_value(false)
}

fn sync_descriptor_configurable_value(mut hidden map[string]Value, key string, configurable bool) {
	if configurable {
		hidden.delete(descriptor_configurable_key(key))
		return
	}
	hidden[descriptor_configurable_key(key)] = bool_value(false)
}

fn sync_descriptor_enumerable_value(mut hidden map[string]Value, key string, enumerable bool) {
	if enumerable {
		hidden[descriptor_enumerable_key(key)] = bool_value(true)
		return
	}
	hidden[descriptor_enumerable_key(key)] = bool_value(false)
}

fn object_define_property_result(target Value, fields map[string]Value, hidden map[string]Value, key string) Value {
	updated := value_with_own_properties(target, fields, hidden)
	if target.kind == .array && is_array_index_property_key(key) {
		return array_value_preserve_metadata_with_length_number(updated, updated.items, array_length_after_index_key_write(target,
			key))
	}
	return updated
}

fn own_property_symbols(base Value) ![]Value {
	match base.kind {
		.object, .func, .native_func, .regexp, .array, .promise {
			mut keys := []string{}
			mut index := property_key_index_for(keys)
			for key, _ in base.fields {
				if is_symbol_property_key(key) {
					append_unique_property_key(mut keys, key, mut index)
				}
			}
			for key, _ in base.hidden {
				if is_internal_storage_key(key) {
					continue
				}
				if is_accessor_storage_key(key) {
					visible := accessor_visible_key(key)
					if is_symbol_property_key(visible) {
						append_unique_property_key(mut keys, visible, mut index)
					}
					continue
				}
				if is_symbol_property_key(key) {
					append_unique_property_key(mut keys, key, mut index)
				}
			}
			append_lazy_own_property_symbols(base, mut keys)
			keys.sort()
			return keys.map(symbol_from_property_key(it))
		}
		.str, .set, .map {
			return []
		}
		else {
			return error('Object.getOwnPropertySymbols target is not object coercible')
		}
	}
}

fn enumerable_symbol_property_keys(base Value) []string {
	match base.kind {
		.object, .func, .native_func, .regexp {
			mut keys := []string{}
			for key, _ in base.fields {
				if is_symbol_property_key(key) {
					keys << key
				}
			}
			keys.sort()
			return keys
		}
		else {
			return []
		}
	}
}

fn object_define_properties_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.defineProperties requires target and descriptors')
	}
	target := values[0]
	descriptors := values[1]
	if target.kind !in [.object, .func, .native_func, .array, .regexp, .promise] {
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
	mut result := Value{}
	if prototype.kind == .null {
		result = object_value_with_hidden({}, {
			null_prototype_object_key: bool_value(true)
		}, '')
	} else if !is_object_like_prototype(prototype) {
		return error('Object.create prototype must be object or null')
	} else {
		result = object_value_with_prototype({}, {}, prototype, '')
	}
	if values.len > 1 && values[1].kind != .undefined {
		result = object_define_properties_values([result, values[1]])!
	}
	return result
}

fn object_get_prototype_of_values(values []Value) !Value {
	base := first_object_static_arg(values, 'Object.getPrototypeOf')!
	return match base.kind {
		.object {
			object_prototype_value(base)
		}
		.func {
			if base.has_proto {
				object_prototype_value(base)
			} else {
				builtin_function_prototype_object()
			}
		}
		.native_func {
			if is_typed_array_native(base.text) {
				builtin_typed_array_intrinsic_constructor()
			} else if is_error_constructor_native_with_error_parent(base.text) {
				builtin_error_constructor()
			} else {
				builtin_function_prototype_object()
			}
		}
		.array {
			object_prototype_value(base)
		}
		.set, .map {
			object_prototype_value(base)
		}
		else {
			error('Object.getPrototypeOf target is not object coercible')
		}
	}
}

fn is_error_constructor_native_with_error_parent(name string) bool {
	if !name.starts_with('Global.') {
		return false
	}
	constructor_name := name.all_after('Global.')
	return constructor_name != 'Error' && is_error_constructor(constructor_name)
}

fn object_set_prototype_of_values(values []Value) !Value {
	if values.len < 2 {
		return error('Object.setPrototypeOf requires target and prototype')
	}
	target := values[0]
	prototype := values[1]
	if !is_object_like_prototype(target) {
		return error('Object.setPrototypeOf target is not object coercible')
	}
	if !is_object_like_prototype(prototype) && prototype.kind != .null {
		return error('Object.setPrototypeOf prototype must be object or null')
	}
	if target.kind == .array {
		return array_value_with_updated_prototype(target, prototype)
	}
	return object_with_updated_prototype(target, prototype)
}

fn object_with_updated_prototype(target Value, prototype Value) Value {
	mut hidden := target.hidden.clone()
	hidden.delete(object_prototype_storage_key)
	hidden.delete(array_indexed_prototype_storage_key)
	if prototype.kind == .null {
		return Value{
			kind:       .object
			text:       target.text
			fields:     target.fields.clone()
			hidden:     hidden
			extensible: target.extensible
			sealed:     target.sealed
			frozen:     target.frozen
		}
	}
	hidden[object_prototype_storage_key] = prototype
	if prototype.kind == .array {
		hidden[array_indexed_prototype_storage_key] = prototype
	}
	return Value{
		kind:         .object
		text:         target.text
		fields:       target.fields.clone()
		hidden:       hidden
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		extensible:   target.extensible
		sealed:       target.sealed
		frozen:       target.frozen
	}
}
