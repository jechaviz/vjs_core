module veloscript_core

const array_unshift_sparse_threshold = 1_000_000.0

fn (mut runtime Runtime) array_unshift_values(receiver Value, values []Value) !Value {
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.unshift receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_unshift_nested_this_update()
		return undefined_value()
	}
	new_length := length + f64(values.len)
	if values.len > 0 && new_length > js_max_safe_integer {
		runtime.clear_array_unshift_nested_this_update()
		return runtime.throw_type_error('Array.prototype.unshift length exceeds maximum safe integer')
	}
	if values.len > 0 {
		current_receiver = runtime.array_unshift_move_existing(current_receiver, object_receiver,
			receiver_ref, length, values.len)!
		if runtime.throwing {
			return undefined_value()
		}
		for index, value in values {
			current_receiver = runtime.array_unshift_set_property(current_receiver, index.str(),
				value, receiver_ref)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	length_setter := array_unshift_length_uses_setter(current_receiver)
	updated := runtime.array_mutation_set_length(current_receiver, new_length)!
	if runtime.throwing {
		return undefined_value()
	}
	final_receiver := if length_setter {
		runtime.array_unshift_live_receiver(object_receiver, updated, receiver_ref)
	} else {
		updated
	}
	runtime.mark_array_unshift_receiver_updated(final_receiver)
	return number_value(new_length)
}

fn (mut runtime Runtime) array_unshift_move_existing(receiver Value, original Value, receiver_ref string, length f64, arg_count int) !Value {
	if length > array_unshift_sparse_threshold {
		return runtime.array_unshift_move_sparse(receiver, original, receiver_ref, length,
			arg_count)!
	}
	mut current_receiver := receiver
	mut from_index := length
	for from_index > 0 {
		from_key := trim_number(from_index - 1.0)
		to_key := trim_number(from_index + f64(arg_count) - 1.0)
		current_receiver = runtime.array_unshift_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
		from_index -= 1.0
	}
	return current_receiver
}

fn (mut runtime Runtime) array_unshift_move_sparse(receiver Value, original Value, receiver_ref string, length f64, arg_count int) !Value {
	mut current_receiver := receiver
	from_indices := array_unshift_sparse_from_indices(current_receiver, length, arg_count)
	for offset := from_indices.len - 1; offset >= 0; offset-- {
		from_number := f64(from_indices[offset])
		from_key := trim_number(from_number)
		to_key := trim_number(from_number + f64(arg_count))
		current_receiver = runtime.array_unshift_move_property(current_receiver, original,
			receiver_ref, from_key, to_key)!
		if runtime.throwing {
			return current_receiver
		}
		if offset == 0 {
			break
		}
	}
	return current_receiver
}

fn (mut runtime Runtime) array_unshift_move_property(receiver Value, original Value, receiver_ref string, from_key string, to_key string) !Value {
	from_exists := runtime.array_unshift_has_property(receiver, from_key)!
	if runtime.throwing {
		return receiver
	}
	if from_exists {
		from_value := runtime.array_unshift_get_property(receiver, from_key)!
		if runtime.throwing {
			return receiver
		}
		live_receiver := runtime.array_unshift_live_receiver(original, receiver, receiver_ref)
		return runtime.array_unshift_set_property(live_receiver, to_key, from_value, receiver_ref)
	}
	return runtime.array_unshift_delete_property(receiver, to_key, receiver_ref)
}

fn (mut runtime Runtime) array_unshift_has_property(receiver Value, key string) !bool {
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}

fn (mut runtime Runtime) array_unshift_get_property(receiver Value, key string) !Value {
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, key)
	}
	return runtime.array_like_index_number_value(receiver, key.f64())
}

fn (mut runtime Runtime) array_unshift_set_property(receiver Value, key string, value Value, receiver_ref string) !Value {
	result := runtime.array_mutation_set_property(receiver, key, value, receiver_ref, 'unshift')!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_unshift_commit_receiver(receiver_ref, result.value)
}

fn (mut runtime Runtime) array_unshift_delete_property(receiver Value, key string, receiver_ref string) !Value {
	updated := runtime.array_mutation_delete_property(receiver, key)!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_unshift_commit_receiver(receiver_ref, updated)
}

fn array_unshift_sparse_from_indices(receiver Value, length f64, arg_count int) []i64 {
	mut seen := map[i64]bool{}
	array_unshift_collect_sparse_indices(receiver.fields, length, arg_count, mut seen)
	array_unshift_collect_sparse_indices(receiver.hidden, length, arg_count, mut seen)
	array_unshift_collect_sparse_indices(receiver.proto_fields, length, arg_count, mut seen)
	array_unshift_collect_sparse_indices(receiver.proto_hidden, length, arg_count, mut seen)
	mut indices := seen.keys()
	indices.sort()
	return indices
}

fn array_unshift_collect_sparse_indices(values map[string]Value, length f64, arg_count int, mut seen map[i64]bool) {
	for raw_key in values.keys() {
		key := accessor_visible_key(raw_key)
		index := array_unshift_property_index(key) or { continue }
		index_number := f64(index)
		if index_number >= 0 && index_number < length {
			seen[index] = true
		}
		from_index := index - i64(arg_count)
		if index_number >= f64(arg_count) && index_number < length + f64(arg_count)
			&& from_index >= 0 {
			seen[from_index] = true
		}
	}
}

fn array_unshift_property_index(key string) ?i64 {
	if key == '' || (key.len > 1 && key[0] == `0`) {
		return none
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return none
		}
	}
	index := key.i64()
	if index < 0 || index.str() != key {
		return none
	}
	return index
}

fn array_unshift_length_uses_setter(receiver Value) bool {
	if receiver.kind !in [.object, .func, .native_func, .date] {
		return false
	}
	return is_callable(object_property_lookup(receiver, accessor_set_key('length')))
}

fn (mut runtime Runtime) array_unshift_commit_receiver(receiver_ref string, updated Value) Value {
	runtime.mark_array_unshift_receiver_updated(updated)
	if receiver_ref == '' {
		return updated
	}
	runtime.assign_name(receiver_ref, updated)
	return runtime.lookup(receiver_ref) or { updated }
}

fn (mut runtime Runtime) array_unshift_live_receiver(original Value, current Value, receiver_ref string) Value {
	if receiver_ref == '' {
		return current
	}
	return runtime.array_callback_live_receiver(original, receiver_ref)
}

fn (mut runtime Runtime) clear_array_unshift_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_unshift_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}
