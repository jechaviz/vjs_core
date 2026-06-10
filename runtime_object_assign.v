module veloscript_core

fn (mut runtime Runtime) object_assign_from_args(args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.object_assign_runtime_values(values)
}

fn (mut runtime Runtime) object_assign_runtime_values(values []Value) !Value {
	if values.len == 0 || values[0].is_nullish() {
		return runtime.throw_type_error('Object.assign target is not object coercible')
	}
	mut target := runtime.object_constructor_value(values[0])
	for source in values[1..] {
		if source.kind == .undefined || source.kind == .null {
			continue
		}
		for key in runtime.object_assign_source_keys(source)! {
			prop_value := runtime.object_assign_source_property_value(source, key)!
			if runtime.throwing {
				return undefined_value()
			}
			target = runtime.object_assign_set(target, key, prop_value)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	return target
}

fn (mut runtime Runtime) object_assign_source_keys(source Value) ![]string {
	raw_keys := runtime.object_assign_source_own_property_keys(source)!
	if runtime.throwing {
		return []string{}
	}
	mut keys := []string{cap: raw_keys.len}
	for key in raw_keys {
		if runtime.object_assign_source_key_enumerable(source, key)! {
			keys << key
		}
		if runtime.throwing {
			return keys
		}
	}
	return keys
}

fn (mut runtime Runtime) object_assign_source_own_property_keys(source Value) ![]string {
	if source.kind == .proxy {
		mut keys := []string{}
		for key in runtime.proxy_own_keys(source)! {
			if runtime.throwing {
				return keys
			}
			keys << property_key(key)
		}
		return keys
	}
	if source.kind in [.number, .bigint, .boolean, .symbol] {
		return []string{}
	}
	if keys := object_assign_string_virtual_index_keys(source) {
		mut all_keys := keys.clone()
		mut index := property_key_index_for(all_keys)
		for key in own_property_names(source)! {
			append_unique_property_key(mut all_keys, key, mut index)
		}
		for symbol in own_property_symbols(source)! {
			append_unique_property_key(mut all_keys, property_key(symbol), mut index)
		}
		return all_keys
	}
	mut keys := own_property_names(source)!
	mut index := property_key_index_for(keys)
	for symbol in own_property_symbols(source)! {
		append_unique_property_key(mut keys, property_key(symbol), mut index)
	}
	return keys
}

fn (mut runtime Runtime) object_assign_source_key_enumerable(source Value, key string) !bool {
	if source.kind == .proxy {
		descriptor := runtime.proxy_get_own_property_descriptor(source, key)!
		if runtime.throwing || descriptor.kind == .undefined {
			return false
		}
		return object_property_lookup(descriptor, 'enumerable').truthy()
	}
	property := own_property(source, key)
	return property.exists && property.enumerable
}

fn object_assign_string_virtual_index_keys(source Value) ?[]string {
	inner := object_assign_string_inner_value(source) or { return none }
	length := string_utf16_len_fast(inner.text)
	mut keys := []string{cap: length}
	for index in 0 .. length {
		keys << index.str()
	}
	return keys
}

fn object_assign_string_inner_value(source Value) ?Value {
	if source.kind == .str {
		return source
	}
	if source.kind == .object && source.text == 'String' {
		inner := primitive_wrapper_inner_value(source)
		if inner.kind == .str {
			return inner
		}
	}
	return none
}

fn (mut runtime Runtime) object_assign_source_property_value(source Value, key string) !Value {
	if value := object_assign_string_virtual_property(source, key) {
		return value
	}
	return runtime.object_get_property_value(source, key)
}

fn object_assign_string_virtual_property(source Value, key string) ?Value {
	inner := object_assign_string_inner_value(source) or { return none }
	if key == 'length' {
		return number_value(string_utf16_len_fast(inner.text))
	}
	if !is_array_index_property_key(key) {
		return none
	}
	index := int(key.i64())
	units := utf16_code_units(inner.text)
	if index < 0 || index >= units.len {
		return none
	}
	return string_value(string_from_utf16_units([units[index]]))
}

fn (mut runtime Runtime) object_assign_set(target Value, key string, value Value) !Value {
	if string_object_virtual_property(target, key) != none {
		return runtime.throw_type_error('Cannot assign to read only property ${key}')
	}
	if target.kind == .proxy {
		runtime.proxy_set_member('', target, key, value) or {
			return runtime.throw_type_error(err.msg())
		}
		if runtime.throwing {
			return undefined_value()
		}
		return target
	}
	if runtime.object_assign_set_accessor(target, key, value)! {
		if runtime.throwing {
			return undefined_value()
		}
		return target
	}
	if !object_allows_property_write(target, key) {
		return runtime.throw_type_error('Cannot assign to read only property ${key}')
	}
	updated := runtime.object_assign_write_data(target, key, value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.object_assign_preserve_target_identity(target, updated)
}

fn (mut runtime Runtime) object_assign_set_accessor(target Value, key string, value Value) !bool {
	own := own_property(target, key)
	if own.exists && own.accessor {
		if is_callable(own.set) {
			runtime.call_callable_value(own.set, [value], target)!
			return true
		}
		runtime.throw_type_error('Cannot assign to read only property ${key}')
		return true
	}
	if prototype := runtime.live_stored_prototype(target) {
		inherited_setter := object_property_lookup(prototype, accessor_set_key(key))
		if is_callable(inherited_setter) {
			runtime.call_callable_value(inherited_setter, [value], target)!
			return true
		}
		inherited_getter := object_property_lookup(prototype, accessor_get_key(key))
		if inherited_getter.kind != .undefined {
			runtime.throw_type_error('Cannot assign to read only property ${key}')
			return true
		}
	}
	if virtual_getter_only_accessor_property(target, key) {
		runtime.throw_type_error('Cannot assign to read only property ${key}')
		return true
	}
	return false
}

fn (mut runtime Runtime) object_assign_write_data(target Value, key string, value Value) !Value {
	if target.kind == .array {
		return runtime.value_with_member_property(target, key, value) or {
			if err.msg() == 'Invalid array length' {
				return runtime.throw_js_error('RangeError', 'Invalid array length')
			}
			return runtime.throw_type_error(err.msg())
		}
	}
	existed := own_property(target, key).exists
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	hidden.delete(lazy_deleted_key(key))
	append_property_order(mut hidden, key, existed)
	if key == 'prototype' || is_private_name(key)
		|| global_object_assignment_prefers_hidden(target, key) || key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	return value_with_own_properties_owned(target, fields, hidden)
}

fn (mut runtime Runtime) object_assign_preserve_target_identity(original Value, updated Value) Value {
	return match original.kind {
		.object {
			runtime.object_value_preserve_identity(original, updated)
		}
		.date {
			runtime.date_value_preserve_identity(original, updated)
		}
		.regexp {
			runtime.regexp_value_preserve_identity(original, updated)
		}
		.proxy {
			runtime.proxy_value_preserve_identity(original, updated)
		}
		else {
			runtime.sync_identity_aliases(original, updated)
			runtime.track_object_identity_tree(updated)
			updated
		}
	}
}
