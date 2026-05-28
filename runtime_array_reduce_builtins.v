module veloscript_core

struct ArrayReduceSeed {
	value Value
	index int
}

fn (mut runtime Runtime) array_reduce_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.reduce receiver is not object coercible')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	length_number := runtime.array_like_length_number_value(object_receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array reduce callback must be a function')
	}
	post_length_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_reduce_sparse_values(object_receiver, receiver_ref, values,
			length_number)
	}
	length := int(length_number)
	mut index := 0
	mut acc := if values.len > 1 {
		values[1]
	} else {
		seed := runtime.array_first_reduce_seed(object_receiver, receiver_ref, length)!
		if runtime.throwing {
			return undefined_value()
		}
		index = seed.index
		seed.value
	}
	for index < length {
		current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
		if runtime.array_reduce_has_property(current_receiver, index)! {
			item := runtime.array_like_index_value(current_receiver, index)!
			if runtime.throwing {
				return undefined_value()
			}
			acc = runtime.call_array_reduce_callback(values[0], acc, item, index, current_receiver)!
			if runtime.throwing {
				return undefined_value()
			}
		}
		index++
	}
	return acc
}

fn (mut runtime Runtime) array_reduce_right_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.reduceRight receiver is not object coercible')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	length_number := runtime.array_like_length_number_value(object_receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array reduceRight callback must be a function')
	}
	post_length_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_reduce_right_sparse_values(object_receiver, receiver_ref, values,
			length_number)
	}
	length := int(length_number)
	mut index := length - 1
	mut acc := if values.len > 1 {
		values[1]
	} else {
		seed := runtime.array_last_reduce_seed(object_receiver, receiver_ref, length)!
		if runtime.throwing {
			return undefined_value()
		}
		index = seed.index
		seed.value
	}
	for index >= 0 {
		current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
		if runtime.array_reduce_has_property(current_receiver, index)! {
			item := runtime.array_like_index_value(current_receiver, index)!
			if runtime.throwing {
				return undefined_value()
			}
			acc = runtime.call_array_reduce_callback(values[0], acc, item, index, current_receiver)!
			if runtime.throwing {
				return undefined_value()
			}
		}
		if index == 0 {
			break
		}
		index--
	}
	return acc
}

fn (mut runtime Runtime) array_reduce_sparse_values(receiver Value, receiver_ref string, values []Value, length_number f64) !Value {
	mut previous := -1.0
	mut acc := if values.len > 1 { values[1] } else { undefined_value() }
	if values.len <= 1 {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		seed_index := array_like_sparse_next_index_number(current_receiver, previous,
			length_number) or {
			return runtime.throw_type_error('Reduce of empty array with no initial value')
		}
		acc = runtime.array_like_index_number_value(current_receiver, seed_index)!
		previous = seed_index
	}
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_next_index_number(current_receiver, previous,
			length_number) or {
			break
		}
		previous = index
		if !runtime.array_reduce_has_property_number(current_receiver, index)! {
			continue
		}
		item := runtime.array_like_index_number_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		acc = runtime.call_array_reduce_callback_number(values[0], acc, item, index,
			current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return acc
}

fn (mut runtime Runtime) array_reduce_right_sparse_values(receiver Value, receiver_ref string, values []Value, length_number f64) !Value {
	mut before := length_number
	mut acc := if values.len > 1 { values[1] } else { undefined_value() }
	if values.len <= 1 {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		seed_index := array_like_sparse_previous_index_number(current_receiver, before,
			length_number) or {
			return runtime.throw_type_error('Reduce of empty array with no initial value')
		}
		acc = runtime.array_like_index_number_value(current_receiver, seed_index)!
		before = seed_index
	}
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_previous_index_number(current_receiver, before,
			length_number) or {
			break
		}
		before = index
		if !runtime.array_reduce_has_property_number(current_receiver, index)! {
			continue
		}
		item := runtime.array_like_index_number_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		acc = runtime.call_array_reduce_callback_number(values[0], acc, item, index,
			current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return acc
}

fn (mut runtime Runtime) array_first_reduce_seed(receiver Value, receiver_ref string, length int) !ArrayReduceSeed {
	mut index := 0
	for index < length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if runtime.array_reduce_has_property(current_receiver, index)! {
			seed := runtime.array_like_index_value(current_receiver, index)!
			return ArrayReduceSeed{
				value: seed
				index: index + 1
			}
		}
		index++
	}
	runtime.throw_type_error('Reduce of empty array with no initial value')
	return ArrayReduceSeed{}
}

fn (mut runtime Runtime) array_last_reduce_seed(receiver Value, receiver_ref string, length int) !ArrayReduceSeed {
	mut index := length - 1
	for index >= 0 {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		if runtime.array_reduce_has_property(current_receiver, index)! {
			seed := runtime.array_like_index_value(current_receiver, index)!
			return ArrayReduceSeed{
				value: seed
				index: index - 1
			}
		}
		if index == 0 {
			break
		}
		index--
	}
	runtime.throw_type_error('Reduce of empty array with no initial value')
	return ArrayReduceSeed{}
}

fn (mut runtime Runtime) array_reduce_has_property(receiver Value, index int) !bool {
	key := index.str()
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}

fn (mut runtime Runtime) array_reduce_has_property_number(receiver Value, index f64) !bool {
	if index >= 0 && index <= max_host_index_integer {
		return runtime.array_reduce_has_property(receiver, int(index))
	}
	key := trim_number(index)
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}
