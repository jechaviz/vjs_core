module veloscript_core

import math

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
	target_len := int(final)
	for items.len < target_len {
		hidden[array_hole_storage_key(items.len)] = bool_value(true)
		items << undefined_value()
	}
	mut index := start
	for index < final {
		item_index := int(index)
		items[item_index] = value
		hidden.delete(array_hole_storage_key(item_index))
		index += 1.0
	}
	with_holes_removed := value_with_own_properties(receiver, receiver.fields, hidden)
	return array_value_preserve_metadata_with_length_number(with_holes_removed, items,
		array_logical_length_number(receiver))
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
