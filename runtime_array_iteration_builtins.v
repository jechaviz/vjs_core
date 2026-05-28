module veloscript_core

import math

fn (mut runtime Runtime) array_includes(base Value, args []Expr) !Value {
	return runtime.array_includes_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_array_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.${name} receiver is not object coercible')
	}
	return match name {
		'at' { runtime.array_at_values(receiver, values) }
		'copyWithin' { runtime.array_copy_within_values(receiver, values) }
		'concat' { runtime.array_concat_values(receiver, values) }
		'entries' { runtime.array_entries_values(receiver) }
		'every' { runtime.array_every_values(receiver, values) }
		'fill' { runtime.array_fill_values(receiver, values) }
		'filter' { runtime.array_filter_values(receiver, values) }
		'find' { runtime.array_find_values(receiver, values) }
		'findIndex' { runtime.array_find_index_values(receiver, values) }
		'findLast' { runtime.array_find_last_values(receiver, values) }
		'findLastIndex' { runtime.array_find_last_index_values(receiver, values) }
		'flat' { runtime.array_flat_values(receiver, values) }
		'flatMap' { runtime.array_flat_map_values(receiver, values) }
		'forEach' { runtime.array_for_each_values(receiver, values) }
		'includes' { runtime.array_includes_values(receiver, values) }
		'indexOf' { runtime.array_index_of_values(receiver, values) }
		'join' { runtime.array_join_values(receiver, values) }
		'keys' { runtime.array_keys_values(receiver) }
		'lastIndexOf' { runtime.array_last_index_of_values(receiver, values) }
		'map' { runtime.array_map_values(receiver, values) }
		'pop' { runtime.array_pop_values(receiver) }
		'push' { runtime.array_push_values(receiver, values) }
		'reduce' { runtime.array_reduce_values(receiver, values) }
		'reduceRight' { runtime.array_reduce_right_values(receiver, values) }
		'reverse' { runtime.throw_type_error('Array.prototype.reverse is not implemented for generic receivers') }
		'shift' { runtime.throw_type_error('Array.prototype.shift is not implemented for generic receivers') }
		'slice' { runtime.array_slice_values(receiver, values) }
		'some' { runtime.array_some_values(receiver, values) }
		'sort' { runtime.throw_type_error('Array.prototype.sort is not implemented for generic receivers') }
		'splice' { runtime.throw_type_error('Array.prototype.splice is not implemented for generic receivers') }
		'toLocaleString' { runtime.array_to_locale_string_values(receiver) }
		'toReversed' { runtime.array_to_reversed_values(receiver) }
		'toSorted' { runtime.array_to_sorted_values(receiver, values) }
		'toSpliced' { runtime.array_to_spliced_values(receiver, values) }
		'toString' { runtime.array_to_string_values(receiver) }
		'unshift' { runtime.throw_type_error('Array.prototype.unshift is not implemented for generic receivers') }
		'values' { runtime.array_values_values(receiver) }
		'with' { runtime.array_with_values(receiver, values) }
		else { error('unsupported Array.prototype.${name}') }
	}
}

fn (mut runtime Runtime) array_includes_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.includes receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	mut current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	if length_number <= 0 {
		return bool_value(false)
	}
	from_was_object := values.len > 1 && values[1].kind == .object
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	if length_number > 1_000_000 && receiver.kind == .object {
		start_number := array_includes_start_number(from_number, length_number)
		return array_like_sparse_includes(current_receiver, needle, start_number, length_number)
	}
	length := int(length_number)
	start := if values.len > 1 {
		array_includes_start_index(from_number, length)
	} else {
		0
	}
	if is_typed_array_value(receiver) && from_was_object
		&& object_property_lookup(receiver, 'fixedLength').truthy() {
		return bool_value(needle.kind == .undefined)
	}
	if is_typed_array_value(receiver) && needle.kind == .undefined && from_was_object {
		return bool_value(true)
	}
	for index in start .. length {
		current_receiver = runtime.array_callback_live_receiver(receiver, receiver_ref)
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if array_search_same_value_zero(item, needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn array_like_sparse_includes(receiver Value, needle Value, start_number f64, length_number f64) !Value {
	for key in receiver.fields.keys() {
		if !decimal_index_key_in_range(key, start_number, length_number) {
			continue
		}
		if array_search_same_value_zero(receiver.fields[key], needle) {
			return bool_value(true)
		}
	}
	for key in receiver.hidden.keys() {
		if !decimal_index_key_in_range(key, start_number, length_number) {
			continue
		}
		if array_search_same_value_zero(receiver.hidden[key], needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn decimal_index_key_in_range(key string, start f64, length f64) bool {
	if key == '' {
		return false
	}
	for ch in key {
		if ch < `0` || ch > `9` {
			return false
		}
	}
	index := key.f64()
	return index >= start && index < length
}

fn array_includes_start_number(from_number f64, length f64) f64 {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	truncated := math.trunc(from_number)
	if truncated >= length {
		return length
	}
	if truncated <= -length {
		return 0
	}
	if truncated < 0 {
		start := length + truncated
		if start < 0 {
			return 0
		}
		return start
	}
	return truncated
}

fn (mut runtime Runtime) array_join_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.join receiver is not object coercible')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	length_number := runtime.array_like_length_number_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.guard_array_items(int(length_number), 'Array.prototype.join')!
	separator := if values.len > 0 { runtime.array_join_separator_value(values[0])! } else { ',' }
	if runtime.throwing {
		return undefined_value()
	}
	if length_number <= 0 {
		return string_value('')
	}
	length := int(length_number)
	mut out := ''
	for index in 0 .. length {
		if index > 0 {
			runtime.guard_string_bytes(out.len + separator.len, 'Array.prototype.join')!
			out += separator
		}
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		part := runtime.array_join_item_value(item)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_string_bytes(out.len + part.len, 'Array.prototype.join')!
		out += part
	}
	return string_value(out)
}

fn (mut runtime Runtime) array_push_values(receiver Value, values []Value) !Value {
	if receiver.kind != .array {
		return number_value(runtime.array_like_length_value(receiver)! + values.len)
	}
	mut items := receiver.items.clone()
	items << values
	return number_value(items.len)
}

fn (mut runtime Runtime) array_like_items_value(receiver Value) ![]Value {
	length := runtime.array_like_length_value(receiver)!
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << runtime.array_like_index_value(receiver, index)!
	}
	return items
}

fn (mut runtime Runtime) array_like_length_value(receiver Value) !int {
	return int(runtime.array_like_length_number_value(receiver)!)
}

fn (mut runtime Runtime) array_like_length_number_value(receiver Value) !f64 {
	if is_typed_array_value(receiver) {
		return f64(runtime.typed_array_current_length(receiver))
	}
	if receiver.kind == .array && receiver.text == 'Arguments' {
		return runtime.array_like_length_from_value(object_property_lookup(receiver, 'length'))!
	}
	if receiver.kind == .array {
		return array_logical_length_number(receiver)
	}
	if receiver.kind == .str {
		return f64(receiver.text.len)
	}
	if prototype := runtime.array_like_primitive_prototype(receiver) {
		length_value := object_property_lookup(prototype, 'length')
		return runtime.array_like_length_from_value(length_value)!
	}
	length_value := if receiver.kind == .proxy {
		runtime.proxy_get(receiver, 'length')!
	} else if receiver.kind in [.object, .array, .func, .native_func] {
		runtime.object_get_property_value(receiver, 'length')!
	} else {
		object_property_lookup(receiver, 'length')
	}
	return runtime.array_like_length_from_value(length_value)
}

fn (mut runtime Runtime) array_like_length_from_value(length_value Value) !f64 {
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0.0
	}
	if is_nan_number(number) || number <= 0 || !is_finite_number(number) {
		if number == math.inf(1) {
			return js_max_safe_integer
		}
		return 0
	}
	if number > js_max_safe_integer {
		return js_max_safe_integer
	}
	return math.trunc(number)
}

fn (mut runtime Runtime) array_fill_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.fill receiver is not object coercible')
	}
	object_receiver := runtime.array_fill_object_receiver(receiver)
	length := runtime.array_like_length_number_value(object_receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	value := if values.len > 0 { values[0] } else { undefined_value() }
	start := runtime.array_fill_index(values, 1, length, 0.0, false)!
	final := runtime.array_fill_index(values, 2, length, length, true)!
	count := final - start
	if count <= 0 {
		return object_receiver
	}
	if count > f64(runtime.policy.max_array_items) {
		return runtime.throw_js_error('RangeError', 'Array.prototype.fill range too large')
	}
	if is_typed_array_value(object_receiver) {
		return runtime.array_fill_typed_array(object_receiver, value, start, final)
	}
	if object_receiver.kind == .array {
		return array_fill_array(object_receiver, value, start, final)
	}
	if object_receiver.kind in [.object, .func, .native_func] {
		return runtime.array_fill_object(object_receiver, value, start, final)
	}
	return object_receiver
}

fn (mut runtime Runtime) array_fill_typed_array(receiver Value, value Value, start f64, final f64) !Value {
	stored := runtime.typed_array_fill_element(receiver.text, value)!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(receiver)
	from := int(start)
	to := int(final)
	if length == 0 || from >= to {
		return receiver
	}
	mut items := receiver.items.clone()
	mut buffer := runtime.typed_array_backing_buffer(receiver) or {
		for index in from .. to {
			if index >= 0 && index < items.len {
				items[index] = stored
			}
		}
		return array_value_preserve_metadata_with_length(receiver, items, length)
	}
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	mut bytes := buffer.items.clone()
	byte_offset := typed_array_byte_offset_value(receiver)
	element_size := typed_array_bytes(receiver.text)
	mut index := from
	for index < to {
		if index >= 0 && index < length {
			if index < items.len {
				items[index] = stored
			}
			byte_index := byte_offset + index * element_size
			if byte_index >= 0 && byte_index < bytes.len {
				bytes[byte_index] = typed_array_low_byte(stored)
			}
		}
		index++
	}
	updated_buffer := runtime.array_buffer_value_preserve_identity(buffer, array_buffer_value_preserve_metadata(buffer,
		bytes))
	if ref := typed_array_buffer_ref_name(receiver) {
		runtime.assign_name(ref, updated_buffer)
	}
	updated := array_value_preserve_metadata_with_length(receiver, items, length)
	return updated
}

fn (mut runtime Runtime) typed_array_fill_element(name string, value Value) !Value {
	if is_bigint_typed_array_constructor(name) {
		return typed_array_element(name, value)
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return typed_array_element(name, number_value(number))
}

fn (runtime Runtime) array_fill_object_receiver(receiver Value) Value {
	return match receiver.kind {
		.boolean { runtime.boolean_object_constructor_values([receiver]) }
		.number { runtime.number_object_constructor_values([receiver]) }
		.str { runtime.string_object_constructor_values([receiver]) }
		else { receiver }
	}
}

fn (mut runtime Runtime) array_fill_index(values []Value, index int, length f64, default_value f64, undefined_uses_default bool) !f64 {
	if index >= values.len {
		return default_value
	}
	if undefined_uses_default && values[index].kind == .undefined {
		return default_value
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0.0
	}
	return clamp_array_fill_index(number, length)
}

fn clamp_array_fill_index(number f64, length f64) f64 {
	if is_nan_number(number) || number == 0 {
		return 0.0
	}
	if !is_finite_number(number) {
		if number < 0 {
			return 0.0
		}
		return length
	}
	truncated := math.trunc(number)
	if truncated < 0 {
		adjusted := length + truncated
		if adjusted < 0 {
			return 0.0
		}
		return adjusted
	}
	if truncated > length {
		return length
	}
	return truncated
}

fn array_fill_array(receiver Value, value Value, start f64, final f64) Value {
	mut items := receiver.items.clone()
	mut hidden := receiver.hidden.clone()
	mut index := start
	for index < final && index < f64(items.len) {
		item_index := int(index)
		items[item_index] = value
		hidden.delete(array_hole_storage_key(item_index))
		index += 1.0
	}
	with_holes_removed := value_with_own_properties(receiver, receiver.fields, hidden)
	return array_value_preserve_metadata(with_holes_removed, items)
}

fn (mut runtime Runtime) array_fill_object(receiver Value, value Value, start f64, final f64) !Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	mut index := start
	for index < final {
		key := trim_number(index)
		if runtime.object_set_property_value(receiver, key, value)! {
			if runtime.throwing {
				return undefined_value()
			}
			index += 1.0
			continue
		}
		fields[key] = value
		hidden.delete(key)
		index += 1.0
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn array_includes_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	truncated := math.trunc(from_number)
	if truncated >= f64(length) {
		return length
	}
	if truncated <= -f64(length) {
		return 0
	}
	if truncated < 0 {
		start := length + int(truncated)
		if start < 0 {
			return 0
		}
		return start
	}
	return int(truncated)
}

fn (mut runtime Runtime) array_index_of(base Value, args []Expr) !Value {
	return runtime.array_index_of_values(base, runtime.eval_argument_values(args)!)
}

fn array_forward_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	return clamp_forward_start(int(math.trunc(from_number)), length)
}

fn clamp_forward_start(index int, length int) int {
	if index >= length {
		return length
	}
	if index < 0 {
		start := length + index
		if start < 0 {
			return 0
		}
		return start
	}
	return index
}

fn (mut runtime Runtime) array_reduce_right(base Value, args []Expr) !Value {
	callback := runtime.array_callback(args)!
	if base.items.len == 0 && args.len < 2 {
		return error('reduceRight of empty array with no initial value')
	}
	array_arg := array_value(base.items)
	mut index := base.items.len - 1
	mut acc := if args.len > 1 {
		runtime.eval_expr(args[1])!
	} else {
		value := base.items[index]
		if index == 0 {
			return value
		}
		index--
		value
	}
	for {
		acc =
			runtime.call_array_reduce_callback(callback, acc, base.items[index], index, array_arg)!
		if index == 0 {
			break
		}
		index--
	}
	return acc
}

fn (mut runtime Runtime) array_last_index_of(base Value, args []Expr) !Value {
	return runtime.array_last_index_of_values(base, runtime.eval_argument_values(args)!)
}

fn array_backward_start_index(from_number f64, length int) int {
	if length == 0 {
		return -1
	}
	if is_nan_number(from_number) {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return -1
		}
		return length - 1
	}
	truncated := int(math.trunc(from_number))
	if truncated >= length {
		return length - 1
	}
	if truncated < 0 {
		return length + truncated
	}
	return truncated
}

fn array_backward_start_number(from_number f64, length f64) f64 {
	if length <= 0 {
		return -1
	}
	if is_nan_number(from_number) {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return -1
		}
		return length - 1
	}
	truncated := math.trunc(from_number)
	if truncated >= length {
		return length - 1
	}
	if truncated < 0 {
		return length + truncated
	}
	return truncated
}

fn array_index_keys(length int) Value {
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << number_value(index)
	}
	return array_value(items)
}

fn array_index_entries(items []Value) Value {
	mut entries := []Value{cap: items.len}
	for index, item in items {
		entries << array_value([number_value(index), item])
	}
	return array_value(entries)
}

fn min_int(left int, right int) int {
	if left < right {
		return left
	}
	return right
}
