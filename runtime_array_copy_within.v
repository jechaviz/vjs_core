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
	if count <= 0 || from == to {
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
