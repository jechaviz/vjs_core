module veloscript_core

import math
import strings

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
		'reverse' { runtime.array_reverse_values(receiver) }
		'shift' { runtime.array_shift_values(receiver) }
		'slice' { runtime.array_slice_values(receiver, values) }
		'some' { runtime.array_some_values(receiver, values) }
		'sort' { runtime.array_sort_values(receiver, values) }
		'splice' { runtime.array_splice_values(receiver, values) }
		'toLocaleString' { runtime.array_to_locale_string_values(receiver) }
		'toReversed' { runtime.array_to_reversed_values(receiver) }
		'toSorted' { runtime.array_to_sorted_values(receiver, values) }
		'toSpliced' { runtime.array_to_spliced_values(receiver, values) }
		'toString' { runtime.array_to_string_values(receiver) }
		'unshift' { runtime.array_unshift_values(receiver, values) }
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
	if is_typed_array_value(receiver) && from_was_object && typed_array_is_fixed_length(receiver) {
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
	mut out := strings.new_builder(runtime_join_builder_capacity(length, separator.len,
		runtime.active_string_budget_limit()))
	mut total_len := 0
	for index in 0 .. length {
		if index > 0 {
			total_len = runtime.guard_string_append_bytes(total_len, separator.len,
				'Array.prototype.join')!
			out.write_string(separator)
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
		total_len = runtime.guard_string_append_bytes(total_len, part.len, 'Array.prototype.join')!
		out.write_string(part)
	}
	return string_value(out.str())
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
	if length_value.kind == .undefined {
		if inherited_length := array_like_inherited_array_length(receiver) {
			return inherited_length
		}
	}
	return runtime.array_like_length_from_value(length_value)
}

fn array_like_inherited_array_length(receiver Value) ?f64 {
	if receiver.kind !in [.object, .func, .native_func, .date] {
		return none
	}
	if prototype := receiver.proto_hidden[array_indexed_prototype_storage_key] {
		if prototype.kind == .array {
			return array_logical_length_number(prototype)
		}
	}
	if prototype := receiver.hidden[object_prototype_storage_key] {
		if prototype.kind == .array {
			return array_logical_length_number(prototype)
		}
	}
	return none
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
