module veloscript_core

struct ArrayMutationSetResult {
	value      Value
	via_setter bool
}

fn (runtime Runtime) array_mutation_accessor_value(receiver Value, key string, setter bool) Value {
	storage_key := if setter { accessor_set_key(key) } else { accessor_get_key(key) }
	if value := receiver.hidden[storage_key] {
		return value
	}
	if receiver.kind == .array {
		if prototype := array_stored_prototype(receiver) {
			if array_prototype_reference_is_live_default(prototype) {
				value := object_property_lookup(runtime.current_array_prototype(), storage_key)
				if value.kind != .undefined {
					return value
				}
			}
		}
		object_prototype := runtime.current_constructor_prototype('Object',
			builtin_object_prototype_object())
		if value := object_prototype.hidden[storage_key] {
			return value
		}
	}
	return object_property_lookup(receiver, storage_key)
}

fn array_mutation_allows_data_write(receiver Value, key string) bool {
	if receiver.kind == .array {
		if receiver.frozen {
			return false
		}
		if is_array_index_property_key(key) && !property_descriptor_writable(receiver, 'length')
			&& key.f64() >= array_logical_length_number(receiver) {
			return false
		}
	}
	if receiver.kind == .object && receiver.text == 'String'
		&& array_like_string_object_index_exists(receiver, key) {
		return false
	}
	return object_allows_property_write(receiver, key)
}

fn (mut runtime Runtime) array_mutation_set_property(receiver Value, key string, value Value, receiver_ref string, operation string) !ArrayMutationSetResult {
	if receiver.kind == .proxy {
		set_trap := runtime.proxy_trap_value(proxy_handler(receiver), 'set')!
		if runtime.throwing {
			return ArrayMutationSetResult{
				value: receiver
			}
		}
		had_set_trap := is_proxy_trap_callable(set_trap)
		runtime.proxy_set_member('', receiver, key, value)!
		if runtime.throwing {
			return ArrayMutationSetResult{
				value: receiver
			}
		}
		mut updated := runtime.array_mutation_proxy_with_data_property(receiver, key, value)
		if had_set_trap {
			_ := runtime.proxy_get_own_property_descriptor(receiver, key)!
			if runtime.throwing {
				return ArrayMutationSetResult{
					value: updated
				}
			}
			if !runtime.proxy_define_property(receiver, key, array_mutation_data_descriptor(value))! {
				runtime.throw_type_error('Proxy defineProperty trap returned false')
				return ArrayMutationSetResult{
					value: updated
				}
			}
			updated = runtime.array_mutation_proxy_with_data_property(updated, key, value)
		}
		return ArrayMutationSetResult{
			value: updated
		}
	}
	setter := runtime.array_mutation_accessor_value(receiver, key, true)
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], receiver)!
		return ArrayMutationSetResult{
			value:      runtime.array_callback_live_receiver(receiver, receiver_ref)
			via_setter: true
		}
	}
	getter := runtime.array_mutation_accessor_value(receiver, key, false)
	if getter.kind != .undefined {
		runtime.throw_type_error('Cannot set getter-only property')
		return ArrayMutationSetResult{
			value: receiver
		}
	}
	if !array_mutation_allows_data_write(receiver, key) {
		runtime.throw_type_error('Cannot set array ${operation} property')
		return ArrayMutationSetResult{
			value: receiver
		}
	}
	return ArrayMutationSetResult{
		value: array_mutation_data_property(receiver, key, value)
	}
}

fn array_mutation_data_property(receiver Value, key string, value Value) Value {
	return match receiver.kind {
		.array {
			array_mutation_array_data_property(receiver, key, value)
		}
		.object, .func, .native_func, .date {
			array_mutation_object_data_property(receiver, key, value)
		}
		else {
			receiver
		}
	}
}

fn array_mutation_array_data_property(receiver Value, key string, value Value) Value {
	if is_array_index_property_key(key) {
		index := int(key.i64())
		if index <= max_host_index_integer {
			return array_mutation_array_host_index(receiver, index, value)
		}
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn (mut runtime Runtime) array_mutation_delete_property(receiver Value, key string) !Value {
	if receiver.kind == .proxy {
		deleted := runtime.proxy_delete_property(receiver, key)!
		if runtime.throwing {
			return receiver
		}
		if !deleted {
			return runtime.throw_type_error('Cannot delete property')
		}
		return runtime.array_mutation_proxy_without_property(receiver, key)
	}
	property := own_property(receiver, key)
	if property.exists && !property.configurable {
		return runtime.throw_type_error('Cannot delete non-configurable property')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	if property.exists && receiver.kind == .array && is_array_index_property_key(key)
		&& key.i64() <= i64(max_host_index_integer) {
		hidden[array_hole_storage_key(int(key.i64()))] = bool_value(true)
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn array_mutation_data_descriptor(value Value) Value {
	return object_value({
		'value':        value
		'writable':     bool_value(true)
		'enumerable':   bool_value(true)
		'configurable': bool_value(true)
	})
}

fn (mut runtime Runtime) array_mutation_proxy_with_data_property(receiver Value, key string, value Value) Value {
	target := runtime.proxy_target_live(receiver)
	updated_target := array_mutation_data_property(target, key, value)
	runtime.array_mutation_sync_proxy_target(receiver, updated_target)
	return proxy_value_with_target(receiver, updated_target)
}

fn (mut runtime Runtime) array_mutation_proxy_without_property(receiver Value, key string) Value {
	target := runtime.proxy_target_live(receiver)
	property := own_property(target, key)
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	if property.exists && target.kind == .array && is_array_index_property_key(key)
		&& key.i64() <= i64(max_host_index_integer) {
		hidden[array_hole_storage_key(int(key.i64()))] = bool_value(true)
	}
	updated_target := value_with_own_properties(target, fields, hidden)
	runtime.array_mutation_sync_proxy_target(receiver, updated_target)
	return proxy_value_with_target(receiver, updated_target)
}

fn (mut runtime Runtime) array_mutation_sync_proxy_target(receiver Value, updated_target Value) {
	ref := receiver.hidden[proxy_target_ref_key] or { return }
	if ref.kind == .str {
		runtime.assign_name(ref.text, updated_target)
	}
}

fn (mut runtime Runtime) array_mutation_set_length(receiver Value, length f64) !Value {
	if receiver.kind == .array {
		return runtime.array_mutation_set_array_length(receiver, length)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return runtime.array_mutation_set_object_length(receiver, length)
	}
	return receiver
}

fn (mut runtime Runtime) array_mutation_set_array_length(receiver Value, length f64) !Value {
	if receiver.frozen || !property_descriptor_writable(receiver, 'length') {
		return runtime.throw_type_error('Cannot set array length')
	}
	if !is_array_length(length) {
		return runtime.throw_js_error('RangeError', 'Invalid array length')
	}
	return array_value_preserve_metadata_with_length_number(receiver, receiver.items, length)
}

fn (mut runtime Runtime) array_mutation_set_object_length(receiver Value, length f64) !Value {
	setter := object_property_lookup(receiver, accessor_set_key('length'))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [number_value(length)], receiver)!
		if runtime.throwing {
			return receiver
		}
		return receiver
	}
	getter := object_property_lookup(receiver, accessor_get_key('length'))
	if getter.kind != .undefined {
		return runtime.throw_type_error('Cannot set getter-only length')
	}
	if !object_allows_property_write(receiver, 'length') {
		return runtime.throw_type_error('Cannot set array length')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if 'length' in hidden {
		hidden['length'] = number_value(length)
	} else {
		fields['length'] = number_value(length)
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn array_mutation_array_host_index(receiver Value, index int, value Value) Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	key := index.str()
	fields.delete(key)
	hidden.delete(key)
	hidden.delete(array_hole_storage_key(index))
	mut items := receiver.items.clone()
	for items.len < index {
		items << undefined_value()
		hidden[array_hole_storage_key(items.len - 1)] = bool_value(true)
	}
	if index == items.len {
		items << value
	} else {
		items[index] = value
	}
	with_items := array_value_preserve_metadata(receiver, items)
	return value_with_own_properties(with_items, fields, hidden)
}

fn array_mutation_object_data_property(receiver Value, key string, value Value) Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	return value_with_own_properties(receiver, fields, hidden)
}
