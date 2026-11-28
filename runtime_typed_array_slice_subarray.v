module vjs_core

import vnum

struct TypedArraySliceBounds {
	start int
	final int
	count int
}

fn (mut runtime Runtime) typed_array_slice(target Expr, base Value, args []Expr) !Value {
	method := 'TypedArray.prototype.slice'
	receiver_ref := typed_array_direct_receiver_ref(target)
	runtime.typed_array_validate_read_target(base, method)!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	values := runtime.eval_typed_array_range_args(args)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.array_callback_live_receiver(base, receiver_ref)
	return runtime.typed_array_slice_from_values(live_base, receiver_ref, length, values, method)
}

fn (mut runtime Runtime) typed_array_slice_values(base Value, values []Value) !Value {
	method := 'TypedArray.prototype.slice'
	receiver_ref := runtime.array_callback_receiver_ref(base)
	runtime.typed_array_validate_read_target(base, method)!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	return runtime.typed_array_slice_from_values(base, receiver_ref, length, values, method)
}

fn (mut runtime Runtime) typed_array_slice_from_values(base Value, receiver_ref string, length int, values []Value, method string) !Value {
	start_number := runtime.typed_array_range_number(values, 0, 0.0, false)!
	if runtime.throwing {
		return undefined_value()
	}
	end_number := if values.len > 1 && values[1].kind != .undefined {
		runtime.typed_array_range_number(values, 1, f64(length), false)!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.array_callback_live_receiver(base, receiver_ref)
	if typed_array_is_fixed_length(live_base) && runtime.typed_array_view_out_of_bounds(live_base) {
		return runtime.throw_type_error('${method} receiver is out of bounds')
	}
	bounds := typed_array_slice_bounds(start_number, end_number, length)
	mut result := runtime.typed_array_species_create(live_base, bounds.count, method)!
	if runtime.throwing {
		return undefined_value()
	}
	if bounds.count > 0 {
		runtime.typed_array_validate_slice_source(live_base, receiver_ref, method)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	for offset in 0 .. bounds.count {
		current_base := runtime.array_callback_live_receiver(live_base, receiver_ref)
		raw_item := runtime.typed_array_current_index_value(current_base, bounds.start + offset)!
		if runtime.throwing {
			return undefined_value()
		}
		item := typed_array_slice_copy_value(current_base, raw_item)
		result = runtime.typed_array_set_current_index(result, offset, item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) typed_array_subarray(target Expr, base Value, args []Expr) !Value {
	method := 'TypedArray.prototype.subarray'
	if !is_typed_array_value(base) {
		return runtime.throw_type_error('${method} receiver is not a TypedArray')
	}
	receiver_ref := typed_array_direct_receiver_ref(target)
	length := runtime.typed_array_current_length(base)
	values := runtime.eval_typed_array_range_args(args)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.array_callback_live_receiver(base, receiver_ref)
	return runtime.typed_array_subarray_from_values(live_base, receiver_ref, length, values, method)
}

fn (mut runtime Runtime) typed_array_subarray_values(base Value, values []Value) !Value {
	method := 'TypedArray.prototype.subarray'
	if !is_typed_array_value(base) {
		return runtime.throw_type_error('${method} receiver is not a TypedArray')
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	return runtime.typed_array_subarray_from_values(base, receiver_ref, length, values, method)
}

fn (mut runtime Runtime) typed_array_subarray_from_values(base Value, receiver_ref string, length int, values []Value, method string) !Value {
	begin_number := runtime.typed_array_range_number(values, 0, 0.0, false)!
	if runtime.throwing {
		return undefined_value()
	}
	end_number := if values.len > 1 && values[1].kind != .undefined {
		runtime.typed_array_range_number(values, 1, f64(length), false)!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.array_callback_live_receiver(base, receiver_ref)
	bounds := typed_array_subarray_bounds(begin_number, end_number, length)
	buffer := runtime.typed_array_subarray_buffer(live_base, receiver_ref)!
	if runtime.throwing {
		return undefined_value()
	}
	byte_offset := typed_array_byte_offset_value(live_base) +
		bounds.start * typed_array_bytes(live_base.text)
	construct_args := runtime.typed_array_subarray_construct_args(live_base, buffer, byte_offset,
		bounds.count, values)
	return runtime.typed_array_species_create_with_args(live_base, construct_args, method)
}

fn typed_array_direct_receiver_ref(target Expr) string {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		return target.args[0].value
	}
	return ''
}

fn (mut runtime Runtime) eval_typed_array_range_args(args []Expr) ![]Value {
	mut values := []Value{cap: 2}
	limit := if args.len < 2 { args.len } else { 2 }
	for index in 0 .. limit {
		values << runtime.eval_expr(args[index])!
		if runtime.throwing {
			return values
		}
	}
	return values
}

fn (mut runtime Runtime) typed_array_range_number(values []Value, index int, default_value f64, undefined_uses_default bool) !f64 {
	if index >= values.len {
		return default_value
	}
	value := values[index]
	if undefined_uses_default && value.kind == .undefined {
		return default_value
	}
	return runtime.to_number_value(value)
}

fn typed_array_slice_bounds(start_number f64, end_number f64, length int) TypedArraySliceBounds {
	start := clamp_index_number(start_number, length)
	final := clamp_index_number(end_number, length)
	count := vnum.max_int(final - start, 0)
	return TypedArraySliceBounds{
		start: start
		final: final
		count: count
	}
}

fn typed_array_subarray_bounds(begin_number f64, end_number f64, length int) TypedArraySliceBounds {
	start := clamp_index_number(begin_number, length)
	final := clamp_index_number(end_number, length)
	count := vnum.max_int(final - start, 0)
	return TypedArraySliceBounds{
		start: start
		final: final
		count: count
	}
}

fn typed_array_is_fixed_length(base Value) bool {
	marker := base.hidden[typed_array_fixed_length_key] or { return false }
	return marker.truthy()
}

fn typed_array_slice_copy_value(base Value, value Value) Value {
	if value.kind == .undefined {
		return typed_array_zero_element(base.text)
	}
	return value
}

fn (mut runtime Runtime) typed_array_validate_slice_source(base Value, receiver_ref string, method string) ! {
	live_base := runtime.array_callback_live_receiver(base, receiver_ref)
	if buffer := runtime.typed_array_backing_buffer(live_base) {
		if runtime.array_buffer_is_detached(buffer) {
			runtime.throw_type_error('ArrayBuffer is detached')
			return
		}
	}
	if typed_array_is_fixed_length(live_base) && runtime.typed_array_view_out_of_bounds(live_base) {
		runtime.throw_type_error('${method} receiver is out of bounds')
	}
}

fn (mut runtime Runtime) typed_array_subarray_buffer(base Value, receiver_ref string) !Value {
	if buffer := runtime.typed_array_backing_buffer(base) {
		return buffer
	}
	buffer := runtime.array_buffer_value_with_identity(typed_array_owned_buffer_value(base))
	mut hidden := base.hidden.clone()
	hidden[typed_array_buffer_value_key] = buffer
	hidden[typed_array_byte_offset_key] = number_value(0)
	hidden[typed_array_fixed_length_key] = bool_value(true)
	updated := value_with_own_properties(base, base.fields, hidden)
	if receiver_ref != '' {
		runtime.assign_name(receiver_ref, updated)
	}
	return buffer
}

fn (runtime Runtime) typed_array_subarray_construct_args(base Value, buffer Value, byte_offset int, count int, values []Value) []Value {
	if runtime.typed_array_subarray_uses_auto_length(base)
		&& (values.len <= 1 || values[1].kind == .undefined) {
		return [buffer, number_value(byte_offset)]
	}
	return [buffer, number_value(byte_offset), number_value(count)]
}

fn (runtime Runtime) typed_array_subarray_uses_auto_length(base Value) bool {
	if typed_array_is_fixed_length(base) {
		return false
	}
	if _ := runtime.typed_array_backing_buffer(base) {
		return true
	}
	return false
}
