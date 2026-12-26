module vjs_core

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
		if object_prototype := runtime.current_constructor_prototype_existing('Object') {
			if value := object_prototype.hidden[storage_key] {
				return value
			}
		}
		if prototype := array_stored_prototype(receiver) {
			if array_prototype_reference_is_live_default(prototype) {
				return undefined_value()
			}
			return object_property_lookup(prototype, storage_key)
		}
		return undefined_value()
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
		if runtime.throwing {
			return ArrayMutationSetResult{
				value: receiver
			}
		}
		live_after := runtime.array_callback_live_receiver(receiver, receiver_ref)
		mut updated := live_after
		if runtime.last_call_this_updated {
			updated = if array_mutation_receiver_changed(receiver, live_after) {
				array_mutation_merge_this_receiver_updates(receiver, live_after,
					runtime.last_call_this_value)
			} else {
				runtime.last_call_this_value
			}
			if receiver_ref != '' {
				runtime.assign_name(receiver_ref, updated)
				updated = runtime.array_callback_live_receiver(updated, receiver_ref)
			}
		}
		return ArrayMutationSetResult{
			value:      updated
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

fn array_mutation_receiver_changed(before Value, after Value) bool {
	if before.kind != after.kind || before.text != after.text {
		return true
	}
	if before.kind == .array {
		return array_logical_length_number(before) != array_logical_length_number(after)
			|| !array_mutation_same_items(before.items, after.items)
			|| !array_mutation_same_map(before.fields, after.fields)
			|| !array_mutation_same_map(before.hidden, after.hidden)
	}
	return !array_mutation_same_map(before.fields, after.fields)
		|| !array_mutation_same_map(before.hidden, after.hidden)
}

fn array_mutation_merge_this_receiver_updates(before Value, live_after Value, this_after Value) Value {
	if !array_mutation_receiver_changed(before, this_after) {
		return live_after
	}
	mut merged := live_after
	if live_after.kind == .array && this_after.kind == .array {
		merged = array_mutation_merge_this_items(before, live_after, this_after)
	}
	fields := array_mutation_overlay_changed_map(before.fields, merged.fields, this_after.fields)
	hidden := array_mutation_overlay_changed_map(before.hidden, merged.hidden, this_after.hidden)
	return value_with_own_properties(merged, fields, hidden)
}

fn array_mutation_merge_this_items(before Value, live_after Value, this_after Value) Value {
	mut items := live_after.items.clone()
	for index, value in this_after.items {
		before_had_value := index < before.items.len
		before_value_changed := !before_had_value || !strict_equal(before.items[index], value)
		hole_changed := array_index_is_hole(before, index) != array_index_is_hole(this_after, index)
		if !before_value_changed && !hole_changed {
			continue
		}
		for items.len < index {
			items << undefined_value()
		}
		if index == items.len {
			items << value
		} else {
			items[index] = value
		}
	}
	return array_value_preserve_metadata(live_after, items)
}

fn array_mutation_overlay_changed_map(before map[string]Value, target map[string]Value, after map[string]Value) map[string]Value {
	mut out := target.clone()
	for key, value in after {
		before_value := before[key] or {
			unsafe { out[key] = value }
			continue
		}
		if !strict_equal(before_value, value) {
			unsafe { out[key] = value }
		}
	}
	for key, before_value in before {
		if _ := after[key] {
			continue
		}
		target_value := out[key] or { continue }
		if strict_equal(target_value, before_value) {
			out.delete(key)
		}
	}
	return out
}

fn array_mutation_same_items(left []Value, right []Value) bool {
	if left.len != right.len {
		return false
	}
	for index, value in left {
		if !strict_equal(value, right[index]) {
			return false
		}
	}
	return true
}

fn array_mutation_same_map(left map[string]Value, right map[string]Value) bool {
	if left.len != right.len {
		return false
	}
	for key, left_value in left {
		right_value := right[key] or { return false }
		if !strict_equal(left_value, right_value) {
			return false
		}
	}
	return true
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
	if length == array_logical_length_number(receiver) {
		return receiver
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
	hidden.delete(key)
	hidden.delete(array_hole_storage_key(index))
	if index > receiver.items.len {
		fields[key] = value
		with_field := value_with_own_properties(receiver, fields, hidden)
		return array_value_preserve_metadata_with_length_number(with_field, receiver.items, array_length_after_index_write_number(receiver,
			index))
	}
	fields.delete(key)
	mut items := if index == receiver.items.len { receiver.items } else { receiver.items.clone() }
	if index == items.len {
		items << value
	} else {
		items[index] = value
	}
	with_items := array_value_preserve_metadata_owned(receiver, items)
	with_fields := value_with_own_properties_owned(with_items, fields, hidden)
	return array_value_preserve_metadata_owned_with_length_number(with_fields, with_fields.items, array_length_after_index_write_number(receiver,
		index))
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
