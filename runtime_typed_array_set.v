module veloscript_core

import math

const typed_array_set_method = 'TypedArray.prototype.set'

struct TypedArraySetOffset {
	index     int
	too_large bool
}

fn (mut runtime Runtime) typed_array_set(target Expr, base Value, args []Expr) !Value {
	if !is_typed_array_value(base) {
		return runtime.throw_type_error('${typed_array_set_method} receiver is not a TypedArray')
	}
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	receiver_ref := typed_array_direct_receiver_ref(target)
	source_ref := typed_array_set_direct_source_ref(args)
	result := runtime.typed_array_set_from_values(base, receiver_ref, values, source_ref)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, result)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return undefined_value()
}

fn (mut runtime Runtime) typed_array_set_values(base Value, values []Value) !Value {
	if !is_typed_array_value(base) {
		return runtime.throw_type_error('${typed_array_set_method} receiver is not a TypedArray')
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	result := runtime.typed_array_set_from_values(base, receiver_ref, values, '')!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return undefined_value()
}

fn (mut runtime Runtime) typed_array_set_from_values(base Value, receiver_ref string, values []Value, source_ref_hint string) !Value {
	initial_target := runtime.typed_array_set_live_target(base, receiver_ref)
	runtime.typed_array_set_validate_initial_target(initial_target)!
	if runtime.throwing {
		return undefined_value()
	}
	source_value := if values.len > 0 { values[0] } else { undefined_value() }
	source_ref := if source_ref_hint != '' {
		source_ref_hint
	} else {
		runtime.array_callback_receiver_ref(source_value)
	}
	offset_value := if values.len > 1 { values[1] } else { undefined_value() }
	offset := runtime.typed_array_set_offset(offset_value)!
	if runtime.throwing {
		return undefined_value()
	}
	source := runtime.typed_array_set_live_source(source_value, source_ref)
	target := runtime.typed_array_set_live_target(initial_target, receiver_ref)
	if is_typed_array_value(source) {
		return runtime.typed_array_set_from_typed_array(target, receiver_ref, offset, source)
	}
	return runtime.typed_array_set_from_array_like(target, receiver_ref, offset, source, source_ref)
}

fn typed_array_set_direct_source_ref(args []Expr) string {
	if args.len > 0 && args[0].kind == .identifier {
		return args[0].value
	}
	return ''
}

fn (mut runtime Runtime) typed_array_set_offset(value Value) !TypedArraySetOffset {
	if value.kind == .undefined {
		return TypedArraySetOffset{}
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return TypedArraySetOffset{}
	}
	if is_nan_number(number) || number == 0 {
		return TypedArraySetOffset{}
	}
	if !is_finite_number(number) {
		if number < 0 {
			runtime.throw_js_error('RangeError', '${typed_array_set_method} offset out of range')
			return TypedArraySetOffset{}
		}
		return TypedArraySetOffset{
			too_large: true
		}
	}
	integer := math.trunc(number)
	if integer < 0 {
		runtime.throw_js_error('RangeError', '${typed_array_set_method} offset out of range')
		return TypedArraySetOffset{}
	}
	if integer > js_max_safe_integer || integer > max_host_index_integer {
		return TypedArraySetOffset{
			too_large: true
		}
	}
	return TypedArraySetOffset{
		index: int(integer)
	}
}

fn (mut runtime Runtime) typed_array_set_from_typed_array(target Value, receiver_ref string, offset TypedArraySetOffset, source Value) !Value {
	runtime.typed_array_validate_write_buffer_state(target, typed_array_set_method)!
	if runtime.throwing {
		return undefined_value()
	}
	target_length := runtime.typed_array_current_length(target)
	runtime.typed_array_validate_read_target(source, typed_array_set_method)!
	if runtime.throwing {
		return undefined_value()
	}
	source_length := runtime.typed_array_current_length(source)
	if typed_array_set_exceeds_target(offset, source_length, target_length) {
		return runtime.throw_js_error('RangeError',
			'${typed_array_set_method} source out of bounds')
	}
	if !typed_array_set_content_types_match(target, source) {
		return runtime.throw_type_error('${typed_array_set_method} source and target content types differ')
	}
	mut snapshot := []Value{cap: source_length}
	for index in 0 .. source_length {
		snapshot << runtime.typed_array_current_index_value(source, index)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	mut result := target
	for index, item in snapshot {
		result = runtime.typed_array_set_live_target(result, receiver_ref)
		result = runtime.typed_array_set_current_index(result, offset.index + index, item)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.typed_array_set_publish_receiver(receiver_ref, result)
	}
	return result
}

fn (mut runtime Runtime) typed_array_set_from_array_like(target Value, receiver_ref string, offset TypedArraySetOffset, source Value, source_ref string) !Value {
	runtime.typed_array_validate_write_buffer_state(target, typed_array_set_method)!
	if runtime.throwing {
		return undefined_value()
	}
	target_length := runtime.typed_array_current_length(target)
	if source.is_nullish() {
		return runtime.throw_type_error('Cannot convert undefined or null to object')
	}
	mut current_source := runtime.typed_array_set_live_source(source, source_ref)
	source_length := runtime.array_like_length_value(current_source)!
	if runtime.throwing {
		return undefined_value()
	}
	current_source = runtime.typed_array_set_live_source(current_source, source_ref)
	if typed_array_set_exceeds_target(offset, source_length, target_length) {
		return runtime.throw_js_error('RangeError',
			'${typed_array_set_method} source out of bounds')
	}
	mut result := target
	for index in 0 .. source_length {
		current_source = runtime.typed_array_set_live_source(current_source, source_ref)
		item := runtime.array_like_index_value(current_source, index)!
		if runtime.throwing {
			return undefined_value()
		}
		current_source = runtime.typed_array_set_live_source(current_source, source_ref)
		result = runtime.typed_array_set_live_target(result, receiver_ref)
		result = runtime.typed_array_set_current_index(result, offset.index + index, item)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.typed_array_set_publish_receiver(receiver_ref, result)
	}
	return result
}

fn typed_array_set_exceeds_target(offset TypedArraySetOffset, source_length int, target_length int) bool {
	if offset.too_large || offset.index > target_length {
		return true
	}
	return source_length > target_length - offset.index
}

fn typed_array_set_content_types_match(target Value, source Value) bool {
	return is_bigint_typed_array_constructor(target.text) == is_bigint_typed_array_constructor(source.text)
}

fn (mut runtime Runtime) typed_array_set_validate_initial_target(target Value) ! {
	if buffer := runtime.typed_array_backing_buffer(target) {
		if array_buffer_immutable(buffer) {
			runtime.throw_type_error('ArrayBuffer is immutable')
		}
	}
}

fn (runtime Runtime) typed_array_set_live_target(current Value, receiver_ref string) Value {
	if receiver_ref == '' {
		return current
	}
	live := runtime.array_callback_live_receiver(current, receiver_ref)
	if is_typed_array_value(live) && live.text == current.text {
		return live
	}
	return current
}

fn (runtime Runtime) typed_array_set_live_source(current Value, source_ref string) Value {
	if source_ref == '' {
		return current
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if value := runtime.scopes[offset].values[source_ref] {
			return value
		}
		if offset == 0 {
			break
		}
	}
	return current
}

fn (mut runtime Runtime) typed_array_set_publish_receiver(receiver_ref string, value Value) {
	if receiver_ref != '' {
		runtime.assign_name(receiver_ref, value)
	}
}
