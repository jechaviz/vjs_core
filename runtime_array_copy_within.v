module veloscript_core

import math

fn (mut runtime Runtime) array_copy_within(target Expr, base Value, args []Expr) !Value {
	receiver_name := if target.args.len > 0 && target.args[0].kind == .identifier {
		target.args[0].value
	} else {
		''
	}
	result := runtime.array_copy_within_values_named(receiver_name, base,
		runtime.eval_argument_values(args)!)!
	if receiver_name != '' {
		runtime.assign_name(receiver_name, result)
	}
	return result
}

fn (mut runtime Runtime) array_copy_within_values(receiver Value, values []Value) !Value {
	return runtime.array_copy_within_values_named('', receiver, values)
}

fn (mut runtime Runtime) array_copy_within_values_named(receiver_name string, receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.copyWithin receiver is not object coercible')
	}
	if receiver.kind == .boolean {
		return runtime.boolean_object_constructor_values([receiver])
	}
	if receiver.kind == .number {
		return runtime.number_object_constructor_values([receiver])
	}
	if receiver.kind == .str {
		return runtime.string_object_constructor_values([receiver])
	}
	if is_typed_array_value(receiver) {
		return runtime.typed_array_copy_within_values(receiver, values)
	}
	if receiver.kind in [.object, .func, .native_func, .proxy] {
		return runtime.object_copy_within_values(receiver, values)
	}
	if receiver.kind != .array {
		return receiver
	}
	length := array_logical_length(receiver)
	to := runtime.array_copy_within_index(values, 0, length, 0, false)!
	from := runtime.array_copy_within_index(values, 1, length, 0, false)!
	effective_receiver := if receiver_name != '' {
		runtime.lookup(receiver_name) or { receiver }
	} else {
		receiver
	}
	effective_length := array_logical_length(effective_receiver)
	truncated_len := min_int(effective_receiver.items.len, effective_length)
	copy_receiver := array_value_preserve_metadata_with_length(effective_receiver,
		effective_receiver.items[..truncated_len], effective_length)
	final := runtime.array_copy_within_index(values, 2, length, length, true)!
	count := min_int(final - from, length - to)
	if count <= 0 {
		return copy_receiver
	}
	mut items := copy_receiver.items.clone()
	mut holes := []int{}
	if from < to && to < from + count {
		runtime.copy_array_items_backward(copy_receiver, mut items, mut holes, from, to, count)!
	} else {
		runtime.copy_array_items_forward(copy_receiver, mut items, mut holes, from, to, count)!
	}
	result_length := max_int(array_logical_length(copy_receiver), items.len)
	base := array_value_preserve_metadata_with_length(copy_receiver, items, result_length)
	return array_value_with_holes(base, holes)
}

fn (mut runtime Runtime) object_copy_within_values(receiver Value, values []Value) !Value {
	length := i64(runtime.array_like_length_number_value(receiver)!)
	to := runtime.array_copy_within_index_i64(values, 0, length, 0, false)!
	from := runtime.array_copy_within_index_i64(values, 1, length, 0, false)!
	final := runtime.array_copy_within_index_i64(values, 2, length, length, true)!
	count := min_i64(final - from, length - to)
	if count <= 0 {
		return receiver
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if from < to && to < from + count {
		mut offset := count - 1
		for {
			runtime.copy_object_array_like_item(receiver, mut fields, mut hidden, from + offset,

				to + offset)!
			if offset == 0 {
				break
			}
			offset--
		}
	} else {
		for offset := i64(0); offset < count; offset++ {
			runtime.copy_object_array_like_item(receiver, mut fields, mut hidden, from + offset,

				to + offset)!
		}
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn (mut runtime Runtime) copy_object_array_like_item(receiver Value, mut fields map[string]Value, mut hidden map[string]Value, from_index i64, to_index i64) ! {
	from_key := from_index.str()
	to_key := to_index.str()
	if runtime.copy_object_has_source(receiver, from_key)! {
		value := runtime.object_get_property_value(receiver, from_key)!
		if runtime.throwing {
			return
		}
		if receiver.kind == .proxy {
			runtime.proxy_set_member('', receiver, to_key, value)!
			return
		}
		if runtime.object_set_property_value(receiver, to_key, value)! {
			return
		}
		if runtime.throwing {
			return
		}
		fields[to_key] = value
		return
	}
	if receiver.kind == .proxy {
		deleted := runtime.proxy_delete_property(receiver, to_key)!
		if runtime.throwing {
			return
		}
		if !deleted {
			runtime.throw_type_error('Proxy deleteProperty trap returned false')
		}
		return
	}
	property := own_property(receiver, to_key)
	if property.exists && !property.configurable {
		runtime.throw_type_error('Cannot delete non-configurable property')
		return
	}
	delete_property_storage(mut fields, mut hidden, to_key)
}

fn (mut runtime Runtime) copy_object_has_source(receiver Value, key string) !bool {
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_concat_has_property(receiver, key)
}

fn (mut runtime Runtime) array_copy_within_index(values []Value, index int, length int, default_value int, undefined_uses_default bool) !int {
	if index >= values.len {
		return default_value
	}
	if undefined_uses_default && values[index].kind == .undefined {
		return default_value
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0
	}
	return clamp_array_copy_index(number, length)
}

fn clamp_array_copy_index(number f64, length int) int {
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		if number < 0 {
			return 0
		}
		return length
	}
	return clamp_index(int(math.trunc(number)), length)
}

fn (mut runtime Runtime) array_copy_within_index_i64(values []Value, index int, length i64, default_value i64, undefined_uses_default bool) !i64 {
	if index >= values.len {
		return default_value
	}
	if undefined_uses_default && values[index].kind == .undefined {
		return default_value
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0
	}
	return clamp_array_copy_index_i64(number, length)
}

fn clamp_array_copy_index_i64(number f64, length i64) i64 {
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		if number < 0 {
			return 0
		}
		return length
	}
	value := i64(math.trunc(number))
	if value < 0 {
		adjusted := length + value
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if value > length {
		return length
	}
	return value
}

fn min_i64(left i64, right i64) i64 {
	if left < right {
		return left
	}
	return right
}

fn (mut runtime Runtime) copy_array_items_forward(receiver Value, mut items []Value, mut holes []int, from int, to int, count int) ! {
	for offset in 0 .. count {
		runtime.copy_array_item(receiver, mut items, mut holes, from + offset, to + offset)!
	}
}

fn (mut runtime Runtime) copy_array_items_backward(receiver Value, mut items []Value, mut holes []int, from int, to int, count int) ! {
	last_target_offset := count - 1
	if last_target_offset < 0 {
		return
	}
	mut offset := last_target_offset
	for {
		runtime.copy_array_item(receiver, mut items, mut holes, from + offset, to + offset)!
		if offset == 0 {
			break
		}
		offset--
	}
}

fn (mut runtime Runtime) copy_array_item(receiver Value, mut items []Value, mut holes []int, from_index int, to_index int) ! {
	if runtime.copy_within_has_source(receiver, from_index) {
		for items.len <= to_index {
			items << undefined_value()
		}
		items[to_index] = runtime.copy_within_source_value(receiver, from_index)!
		return
	}
	if to_index < items.len {
		items[to_index] = undefined_value()
	}
	holes << to_index
}

fn (runtime Runtime) copy_within_has_source(receiver Value, index int) bool {
	if receiver.kind == .array {
		if array_has_index_property(receiver, index) {
			return true
		}
		key := index.str()
		return runtime.current_array_prototype_property(key).kind != .undefined
			|| runtime.current_object_prototype_property(key).kind != .undefined
	}
	return runtime.array_concat_has_property(receiver, index.str())
}

fn (mut runtime Runtime) copy_within_source_value(receiver Value, index int) !Value {
	if index >= 0 && index < receiver.items.len {
		return receiver.items[index]
	}
	return runtime.array_like_index_value(receiver, index)
}
