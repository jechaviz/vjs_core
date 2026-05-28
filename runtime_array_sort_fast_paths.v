module veloscript_core

fn (mut runtime Runtime) array_sort_can_fast_array_writeback(receiver Value, length int, item_count int) bool {
	if receiver.kind != .array || receiver.text == 'Arguments' || is_typed_array_value(receiver)
		|| receiver.frozen || !receiver.extensible || length > max_host_index_integer {
		return false
	}
	if array_sort_storage_has_index_accessor(receiver.hidden, length)
		|| array_sort_storage_has_index_accessor(receiver.proto_hidden, length)
		|| array_sort_storage_has_blocking_index_descriptor(receiver.hidden, length, item_count) {
		return false
	}
	if prototype := array_stored_prototype(receiver) {
		if array_prototype_reference_is_live_default(prototype) {
			current := runtime.current_array_prototype()
			if array_sort_storage_has_index_accessor(current.hidden, length)
				|| array_sort_storage_has_index_accessor(current.proto_hidden, length) {
				return false
			}
		} else if array_sort_storage_has_index_accessor(prototype.hidden, length)
			|| array_sort_storage_has_index_accessor(prototype.proto_hidden, length) {
			return false
		}
	}
	object_prototype := runtime.current_constructor_prototype('Object',
		builtin_object_prototype_object())
	if array_sort_storage_has_index_accessor(object_prototype.hidden, length)
		|| array_sort_storage_has_index_accessor(object_prototype.proto_hidden, length) {
		return false
	}
	return true
}

fn array_sort_storage_has_index_accessor(storage map[string]Value, length int) bool {
	for raw_key in storage.keys() {
		if !is_accessor_storage_key(raw_key) {
			continue
		}
		key := accessor_visible_key(raw_key)
		if decimal_index_key_in_range(key, 0.0, f64(length)) {
			return true
		}
	}
	return false
}

fn array_sort_storage_has_blocking_index_descriptor(storage map[string]Value, length int, item_count int) bool {
	for raw_key, value in storage {
		if raw_key.starts_with(descriptor_writable_prefix) {
			key := raw_key[descriptor_writable_prefix.len..]
			if decimal_index_key_in_range(key, 0.0, f64(item_count)) && !value.truthy() {
				return true
			}
			continue
		}
		if raw_key.starts_with(descriptor_configurable_prefix) {
			key := raw_key[descriptor_configurable_prefix.len..]
			if decimal_index_key_in_range(key, f64(item_count), f64(length)) && !value.truthy() {
				return true
			}
		}
	}
	return false
}

fn (mut runtime Runtime) array_sort_fast_array_writeback(receiver Value, items []Value, length int) Value {
	mut next_items := receiver.items.clone()
	for next_items.len < items.len {
		next_items << undefined_value()
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	for index, item in items {
		key := index.str()
		delete_property_storage(mut fields, mut hidden, key)
		hidden.delete(array_hole_storage_key(index))
		next_items[index] = item
	}
	for index in items.len .. length {
		key := index.str()
		existed := has_own_property(receiver, key)
		delete_property_storage(mut fields, mut hidden, key)
		if existed {
			hidden[array_hole_storage_key(index)] = bool_value(true)
		}
	}
	if length == next_items.len {
		hidden.delete(array_length_storage_key)
	} else {
		hidden[array_length_storage_key] = number_value(f64(length))
	}
	mut updated := array_value_preserve_metadata_owned(receiver, next_items)
	updated.fields = fields.clone()
	updated.hidden = hidden.clone()
	return updated
}

fn (mut runtime Runtime) array_sort_fast_numeric_property_compare(comparator Value, left Value, right Value) ?f64 {
	if comparator.kind != .func || comparator.params.len < 2 || comparator.body.len != 1 {
		return none
	}
	stmt := comparator.body[0]
	if stmt.kind != .return_stmt || stmt.value.kind != .binary || stmt.value.value != '-' {
		return none
	}
	param_left := comparator.params[0]
	param_right := comparator.params[1]
	expr_left := stmt.value.args[0]
	expr_right := stmt.value.args[1]
	if prop := array_sort_member_param(expr_left, param_left) {
		right_prop := array_sort_member_param(expr_right, param_right) or { return none }
		if prop != right_prop {
			return none
		}
		left_number := array_sort_numeric_own_property(left, prop) or { return none }
		right_number := array_sort_numeric_own_property(right, prop) or { return none }
		return left_number - right_number
	}
	if prop := array_sort_member_param(expr_left, param_right) {
		left_prop := array_sort_member_param(expr_right, param_left) or { return none }
		if prop != left_prop {
			return none
		}
		left_number := array_sort_numeric_own_property(left, prop) or { return none }
		right_number := array_sort_numeric_own_property(right, prop) or { return none }
		return right_number - left_number
	}
	return none
}

fn array_sort_member_param(expr Expr, param string) ?string {
	if expr.kind != .member || expr.args.len != 1 {
		return none
	}
	base := expr.args[0]
	if base.kind != .identifier || base.value != param {
		return none
	}
	return expr.value
}

fn array_sort_numeric_own_property(value Value, prop string) ?f64 {
	if value.kind !in [.object, .array, .func, .native_func, .date] {
		return none
	}
	if _ := value.hidden[accessor_get_key(prop)] {
		return none
	}
	if _ := value.hidden[accessor_set_key(prop)] {
		return none
	}
	property := value.fields[prop] or { value.hidden[prop] or { return none } }
	if property.kind != .number {
		return none
	}
	return property.number
}
