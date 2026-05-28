module veloscript_core

import math

fn (mut runtime Runtime) array_reverse_values(receiver Value) !Value {
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	if is_typed_array_value(object_receiver) {
		return runtime.array_reverse_typed_array_values(object_receiver, receiver_ref)
	}
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_reverse_nested_this_update()
		return undefined_value()
	}
	middle := math.floor(length / 2.0)
	mut lower := 0.0
	for lower < middle {
		upper := length - lower - 1.0
		lower_key := trim_number(lower)
		upper_key := trim_number(upper)
		lower_exists := runtime.array_reverse_has_property(current_receiver, lower_key)!
		if runtime.throwing {
			return undefined_value()
		}
		mut lower_value := undefined_value()
		if lower_exists {
			lower_value = runtime.array_reverse_get_property(current_receiver, lower_key)!
			if runtime.throwing {
				return undefined_value()
			}
			current_receiver = runtime.array_reverse_live_receiver(object_receiver,
				current_receiver, receiver_ref)
		}
		upper_exists := runtime.array_reverse_has_property(current_receiver, upper_key)!
		if runtime.throwing {
			return undefined_value()
		}
		mut upper_value := undefined_value()
		if upper_exists {
			upper_value = runtime.array_reverse_get_property(current_receiver, upper_key)!
			if runtime.throwing {
				return undefined_value()
			}
			current_receiver = runtime.array_reverse_live_receiver(object_receiver,
				current_receiver, receiver_ref)
		}
		current_receiver = runtime.array_reverse_swap_pair(current_receiver, receiver_ref,
			lower_key, lower_value, lower_exists, upper_key, upper_value, upper_exists)!
		if runtime.throwing {
			return undefined_value()
		}
		lower += 1.0
	}
	runtime.mark_array_reverse_receiver_updated(current_receiver)
	return current_receiver
}

fn (mut runtime Runtime) array_reverse_typed_array_values(receiver Value, receiver_ref string) !Value {
	mut current_receiver := receiver
	length := runtime.typed_array_current_length(current_receiver)
	for lower := 0; lower < length / 2; lower++ {
		upper := length - lower - 1
		lower_value := runtime.typed_array_current_index_value(current_receiver, lower)!
		if runtime.throwing {
			return undefined_value()
		}
		upper_value := runtime.typed_array_current_index_value(current_receiver, upper)!
		if runtime.throwing {
			return undefined_value()
		}
		current_receiver = runtime.typed_array_set_current_index(current_receiver, lower,
			upper_value)!
		if runtime.throwing {
			return undefined_value()
		}
		current_receiver = runtime.typed_array_set_current_index(current_receiver, upper,
			lower_value)!
		if runtime.throwing {
			return undefined_value()
		}
		current_receiver = runtime.array_reverse_commit_receiver(receiver_ref, current_receiver)
	}
	runtime.mark_array_reverse_receiver_updated(current_receiver)
	return current_receiver
}

fn (mut runtime Runtime) array_reverse_swap_pair(receiver Value, receiver_ref string, lower_key string, lower_value Value, lower_exists bool, upper_key string, upper_value Value, upper_exists bool) !Value {
	mut current_receiver := receiver
	if lower_exists && upper_exists {
		current_receiver = runtime.array_reverse_set_property(current_receiver, lower_key,
			upper_value, receiver_ref)!
		current_receiver = runtime.array_reverse_set_property(current_receiver, upper_key,
			lower_value, receiver_ref)!
		return current_receiver
	}
	if !lower_exists && upper_exists {
		current_receiver = runtime.array_reverse_set_property(current_receiver, lower_key,
			upper_value, receiver_ref)!
		current_receiver = runtime.array_reverse_delete_property(current_receiver, upper_key,
			receiver_ref)!
		return current_receiver
	}
	if lower_exists && !upper_exists {
		current_receiver = runtime.array_reverse_delete_property(current_receiver, lower_key,
			receiver_ref)!
		current_receiver = runtime.array_reverse_set_property(current_receiver, upper_key,
			lower_value, receiver_ref)!
	}
	return current_receiver
}

fn (mut runtime Runtime) array_reverse_has_property(receiver Value, key string) !bool {
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}

fn (mut runtime Runtime) array_reverse_get_property(receiver Value, key string) !Value {
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, key)
	}
	return runtime.array_like_index_number_value(receiver, key.f64())
}

fn (mut runtime Runtime) array_reverse_set_property(receiver Value, key string, value Value, receiver_ref string) !Value {
	if receiver.kind == .proxy {
		had_set_trap := is_proxy_trap_callable(proxy_trap(proxy_handler(receiver), 'set'))
		runtime.proxy_set_member('', receiver, key, value)!
		if runtime.throwing {
			return receiver
		}
		mut updated := runtime.array_reverse_proxy_with_data_property(receiver, key, value)
		if had_set_trap {
			_ := runtime.proxy_get_own_property_descriptor(receiver, key)!
			if runtime.throwing {
				return updated
			}
			if !runtime.proxy_define_property(receiver, key, array_reverse_data_descriptor(value))! {
				return runtime.throw_type_error('Proxy defineProperty trap returned false')
			}
			updated = runtime.array_reverse_proxy_with_data_property(updated, key, value)
		}
		return runtime.array_reverse_commit_receiver(receiver_ref, updated)
	}
	setter := runtime.array_mutation_accessor_value(receiver, key, true)
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], receiver)!
		if runtime.throwing {
			return receiver
		}
		live_receiver := runtime.array_reverse_live_receiver(receiver, receiver, receiver_ref)
		return runtime.array_reverse_commit_receiver(receiver_ref, live_receiver)
	}
	getter := runtime.array_mutation_accessor_value(receiver, key, false)
	if getter.kind != .undefined {
		return runtime.throw_type_error('Cannot set getter-only property')
	}
	if !array_mutation_allows_data_write(receiver, key) {
		return runtime.throw_type_error('Cannot set array reverse property')
	}
	updated := array_mutation_data_property(receiver, key, value)
	return runtime.array_reverse_commit_receiver(receiver_ref, updated)
}

fn (mut runtime Runtime) array_reverse_delete_property(receiver Value, key string, receiver_ref string) !Value {
	if receiver.kind == .proxy {
		deleted := runtime.proxy_delete_property(receiver, key)!
		if runtime.throwing {
			return receiver
		}
		if !deleted {
			return runtime.throw_type_error('Cannot delete property')
		}
		updated := runtime.array_reverse_proxy_without_property(receiver, key)
		return runtime.array_reverse_commit_receiver(receiver_ref, updated)
	}
	property := own_property(receiver, key)
	if property.exists && !property.configurable {
		return runtime.throw_type_error('Cannot delete non-configurable property')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	if receiver.kind == .array && is_array_index_property_key(key)
		&& key.i64() <= i64(max_host_index_integer) {
		hidden[array_hole_storage_key(int(key.i64()))] = bool_value(true)
	}
	updated := value_with_own_properties(receiver, fields, hidden)
	return runtime.array_reverse_commit_receiver(receiver_ref, updated)
}

fn array_reverse_data_descriptor(value Value) Value {
	return object_value({
		'value':        value
		'writable':     bool_value(true)
		'enumerable':   bool_value(true)
		'configurable': bool_value(true)
	})
}

fn (mut runtime Runtime) array_reverse_proxy_with_data_property(receiver Value, key string, value Value) Value {
	target := runtime.proxy_target_live(receiver)
	updated_target := array_mutation_data_property(target, key, value)
	runtime.array_reverse_sync_proxy_target(receiver, updated_target)
	return proxy_value_with_target(receiver, updated_target)
}

fn (mut runtime Runtime) array_reverse_proxy_without_property(receiver Value, key string) Value {
	target := runtime.proxy_target_live(receiver)
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	updated_target := value_with_own_properties(target, fields, hidden)
	runtime.array_reverse_sync_proxy_target(receiver, updated_target)
	return proxy_value_with_target(receiver, updated_target)
}

fn (mut runtime Runtime) array_reverse_sync_proxy_target(receiver Value, updated_target Value) {
	ref := receiver.hidden[proxy_target_ref_key] or { return }
	if ref.kind == .str {
		runtime.assign_name(ref.text, updated_target)
	}
}

fn (mut runtime Runtime) array_reverse_commit_receiver(receiver_ref string, updated Value) Value {
	runtime.mark_array_reverse_receiver_updated(updated)
	if receiver_ref == '' {
		return updated
	}
	runtime.assign_name(receiver_ref, updated)
	return runtime.lookup(receiver_ref) or { updated }
}

fn (mut runtime Runtime) array_reverse_live_receiver(original Value, current Value, receiver_ref string) Value {
	if receiver_ref == '' {
		return current
	}
	return runtime.array_callback_live_receiver(original, receiver_ref)
}

fn (mut runtime Runtime) clear_array_reverse_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_reverse_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}
