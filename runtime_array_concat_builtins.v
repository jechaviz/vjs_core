module veloscript_core

import math

fn (mut runtime Runtime) array_concat_values(receiver Value, values []Value) !Value {
	if array_concat_dense_simple_append(receiver, values) {
		runtime.guard_array_items(receiver.items.len + values.len, 'Array.prototype.concat') or {
			return runtime.throw_js_error('RangeError', err.msg())
		}
		mut items := receiver.items.clone()
		items << values
		return runtime.array_value(items)
	}
	if array_concat_dense_array_append(receiver, values) {
		return runtime.array_concat_dense_array_values(receiver, values)!
	}
	species_result := runtime.array_concat_species_constructed(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if array_concat_can_return_view(receiver, values) {
		value := values[0]
		return array_concat_view_value(value, runtime.array_concat_value_length_value(value)!)
	}
	mut acc := ArrayConcatAccumulator{}
	runtime.array_concat_append_value(mut acc, runtime.array_concat_receiver_value(receiver))!
	for value in values {
		runtime.array_concat_append_value(mut acc, value)!
	}
	result := acc.array_value()
	if species_result.kind != .undefined {
		if array_concat_result_is_empty(result) {
			return species_result
		}
		if !species_result.extensible && array_concat_created_property_count(result) > 0 {
			return runtime.throw_type_error('Array species result is not extensible')
		}
		if array_concat_species_blocks_created_properties(species_result, result) {
			return runtime.throw_type_error('Array species result blocks created properties')
		}
		return array_value_with_updated_prototype(result, object_prototype_value(species_result))
	}
	return result
}

fn array_concat_dense_simple_append(receiver Value, values []Value) bool {
	if receiver.kind != .array || receiver.fields.len > 0
		|| array_logical_length(receiver) != receiver.items.len {
		return false
	}
	for key, _ in receiver.hidden {
		if key == 'constructor' || key.starts_with(accessor_get_prefix)
			|| key.starts_with(accessor_set_prefix) {
			return false
		}
	}
	for value in values {
		if array_concat_may_require_observable_spread_check(value) {
			return false
		}
	}
	return true
}

fn array_concat_dense_array_append(receiver Value, values []Value) bool {
	if !array_concat_dense_default_array(receiver) {
		return false
	}
	for value in values {
		if value.kind == .array {
			if !array_concat_dense_default_array(value) {
				return false
			}
			continue
		}
		if array_concat_may_require_observable_spread_check(value) {
			return false
		}
	}
	return true
}

fn array_concat_dense_default_array(value Value) bool {
	if value.kind != .array || is_typed_array_value(value) || value.fields.len > 0
		|| array_logical_length(value) != value.items.len {
		return false
	}
	spreadable_key := property_key(symbol_is_concat_spreadable_value())
	if has_property(value, spreadable_key) {
		return false
	}
	for key, _ in value.hidden {
		if key != object_prototype_storage_key {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) array_concat_dense_array_values(receiver Value, values []Value) !Value {
	mut total := receiver.items.len
	for value in values {
		total += if value.kind == .array { value.items.len } else { 1 }
	}
	runtime.guard_array_items(total, 'Array.prototype.concat') or {
		return runtime.throw_js_error('RangeError', err.msg())
	}
	mut items := []Value{cap: total}
	items << receiver.items
	for value in values {
		if value.kind == .array {
			items << value.items
		} else {
			items << value
		}
	}
	return runtime.array_value(items)
}

fn array_concat_may_require_observable_spread_check(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .regexp, .date, .set, .map, .promise,
		.proxy]
}

fn array_concat_result_is_empty(value Value) bool {
	return value.kind == .array && array_logical_length_number(value) == 0.0
}

fn array_concat_created_property_count(value Value) int {
	return value.items.len + value.fields.len
}

fn array_concat_species_blocks_created_properties(species_result Value, result Value) bool {
	for index in 0 .. result.items.len {
		if array_concat_species_blocks_property(species_result, index.str()) {
			return true
		}
	}
	for key, _ in result.fields {
		if array_concat_species_blocks_property(species_result, key) {
			return true
		}
	}
	return false
}

fn array_concat_species_blocks_property(species_result Value, key string) bool {
	property := own_property(species_result, key)
	return property.exists && !property.configurable
}

fn (runtime Runtime) array_concat_receiver_value(receiver Value) Value {
	return match receiver.kind {
		.number { runtime.number_object_constructor_values([receiver]) }
		.boolean { runtime.boolean_object_constructor_values([receiver]) }
		.str { runtime.string_object_constructor_values([receiver]) }
		else { receiver }
	}
}

fn (mut runtime Runtime) array_concat_result_length_value(receiver Value, values []Value) !int {
	mut length := runtime.array_concat_value_length_value(receiver)!
	for value in values {
		length += runtime.array_concat_value_length_value(value)!
	}
	return length
}

fn (mut runtime Runtime) array_concat_value_length_value(value Value) !int {
	if !runtime.array_concat_spreads_value(value)! {
		return 1
	}
	if is_typed_array_value(value) {
		length_value := runtime.object_get_property_value(value, 'length')!
		if length_value.kind != .undefined {
			number := runtime.to_number_value(length_value)!
			if runtime.throwing {
				return 0
			}
			length := int(number)
			return if length > 0 { length } else { 0 }
		}
		return runtime.typed_array_current_length(value)
	}
	if value.kind == .array {
		return array_logical_length(value)
	}
	length_value := runtime.array_concat_property_value(value, 'length')!
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0
	}
	length := int(number)
	return if length > 0 { length } else { 0 }
}

fn (mut runtime Runtime) array_concat_value_length_number(value Value) !f64 {
	if !runtime.array_concat_spreads_value(value)! {
		return 1.0
	}
	if is_typed_array_value(value) {
		length_value := runtime.object_get_property_value(value, 'length')!
		if length_value.kind != .undefined {
			number := runtime.to_number_value(length_value)!
			if runtime.throwing {
				return 0.0
			}
			return to_length_number(number)
		}
		return f64(runtime.typed_array_current_length(value))
	}
	if value.kind == .array {
		return f64(array_logical_length(value))
	}
	length_value := runtime.array_concat_property_value(value, 'length')!
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0.0
	}
	return to_length_number(number)
}

fn to_length_number(number f64) f64 {
	if !is_finite_number(number) {
		return if number > 0 { js_max_safe_integer } else { 0.0 }
	}
	if number <= 0.0 {
		return 0.0
	}
	if number > js_max_safe_integer {
		return js_max_safe_integer
	}
	return math.floor(number)
}

fn array_concat_can_return_view(receiver Value, values []Value) bool {
	return receiver.kind == .array && array_logical_length(receiver) == 0 && values.len == 1
		&& is_typed_array_value(values[0]) && array_concat_spreads(values[0])
}

fn (mut runtime Runtime) array_concat_append_value(mut acc ArrayConcatAccumulator, value Value) ! {
	if runtime.array_concat_spreads_value(value)! {
		runtime.array_concat_append_items(mut acc, value)!
		return
	}
	acc.append_value(concat_single_value(value))
}

fn (mut runtime Runtime) array_concat_spreads_value(value Value) !bool {
	if !array_concat_may_require_observable_spread_check(value) {
		return false
	}
	spreadable_key := property_key(symbol_is_concat_spreadable_value())
	spreadable := runtime.array_concat_property_value(value, spreadable_key)!
	if runtime.throwing {
		return false
	}
	if spreadable.kind != .undefined {
		return spreadable.truthy()
	}
	return runtime.array_concat_default_is_array(value)!
}

fn concat_single_value(value Value) Value {
	return value
}

fn (mut runtime Runtime) array_concat_default_is_array(value Value) !bool {
	mut source := value
	for source.kind == .proxy {
		if runtime.proxy_is_revoked(source) {
			runtime.throw_type_error('Proxy has been revoked')
			return false
		}
		source = proxy_target(source)
	}
	return source.kind == .array && !is_typed_array_value(source)
}

fn (mut runtime Runtime) array_concat_append_items(mut acc ArrayConcatAccumulator, value Value) ! {
	if is_typed_array_value(value) {
		length := runtime.array_concat_value_length_value(value)!
		if !runtime.array_concat_guard_append_length(acc, f64(length)) {
			return
		}
		for index in 0 .. length {
			acc.append_value(runtime.typed_array_current_index_value(value, index)!)
		}
		return
	}
	if value.kind == .array {
		length := array_logical_length(value)
		if !runtime.array_concat_guard_append_length(acc, f64(length)) {
			return
		}
		for index in 0 .. length {
			key := index.str()
			if runtime.array_concat_has_property(value, key) {
				item := runtime.object_get_property_value(value, key)!
				if runtime.throwing {
					return
				}
				acc.append_value(item)
			} else {
				acc.append_hole()
			}
		}
		return
	}
	length_number := runtime.array_concat_value_length_number(value)!
	if !runtime.array_concat_guard_append_length(acc, length_number) {
		return
	}
	if length_number > max_host_index_integer {
		runtime.array_concat_append_sparse_array_like_items(mut acc, value, length_number)!
		return
	}
	length := int(length_number)
	for index in 0 .. length {
		key := index.str()
		if runtime.array_concat_has_property_value(value, key)! {
			acc.append_value(runtime.array_concat_property_value(value, key)!)
		} else {
			acc.append_hole()
		}
	}
}

fn (mut runtime Runtime) array_concat_property_value(value Value, key string) !Value {
	if virtual := string_object_virtual_property(value, key) {
		return virtual
	}
	own := runtime.array_concat_own_property_value(value, key)!
	if own.found {
		return own.value
	}
	if prototype := runtime.array_concat_primitive_wrapper_prototype(value) {
		property := runtime.prototype_own_property_value(prototype, key, value)!
		if runtime.throwing || property.kind != .undefined || has_own_property(prototype, key) {
			return property
		}
		inherited := object_property_lookup(prototype, key)
		if inherited.kind != .undefined || has_property(prototype, key) {
			return inherited
		}
	}
	return runtime.object_get_property_value(value, key)!
}

struct ArrayConcatPropertyResult {
	found bool
	value Value
}

fn (mut runtime Runtime) array_concat_own_property_value(value Value, key string) !ArrayConcatPropertyResult {
	if own := own_data_property_value(value, key) {
		return ArrayConcatPropertyResult{
			found: true
			value: runtime.live_identity_value(own)
		}
	}
	if getter := own_accessor_getter_value(value, key) {
		if is_callable(getter) {
			result, updated := runtime.call_callable_value_with_this_result(getter, [], value)!
			runtime.last_property_receiver_updated = true
			runtime.last_property_receiver_value = updated
			return ArrayConcatPropertyResult{
				found: true
				value: result
			}
		}
		return ArrayConcatPropertyResult{
			found: true
			value: undefined_value()
		}
	}
	return ArrayConcatPropertyResult{}
}

fn (mut runtime Runtime) array_concat_has_property_value(value Value, key string) !bool {
	if runtime.array_concat_has_property(value, key) {
		return true
	}
	if _ := string_object_virtual_property(value, key) {
		return true
	}
	if prototype := runtime.array_concat_primitive_wrapper_prototype(value) {
		return runtime.has_property_runtime(prototype, key)!
	}
	return false
}

fn (runtime Runtime) array_concat_primitive_wrapper_prototype(value Value) ?Value {
	if value.kind != .object {
		return none
	}
	if value.text !in ['Boolean', 'Number', 'String', 'BigInt', 'Symbol'] {
		return none
	}
	return runtime.current_constructor_prototype_existing(value.text)
}

fn (mut runtime Runtime) array_concat_guard_append_length(acc ArrayConcatAccumulator, length f64) bool {
	if acc.length + length > js_max_safe_integer {
		runtime.throw_type_error('Array.prototype.concat length exceeds maximum safe integer')
		return false
	}
	if acc.length + length <= f64(max_host_index_integer) {
		runtime.guard_array_items(int(acc.length + length), 'Array.prototype.concat') or {
			runtime.throw_js_error('RangeError', err.msg())
			return false
		}
	}
	return true
}

fn typed_array_concat_length(value Value) int {
	length_value := object_property_lookup(value, 'length')
	if length_value.kind == .undefined {
		return array_logical_length(value)
	}
	length := int(to_number(length_value))
	if length <= 0 {
		return 0
	}
	return length
}

fn array_receiver_name(target Expr, method string) !string {
	if target.args.len == 0 || target.args[0].kind != .identifier {
		return error('array ${method} requires assignable receiver')
	}
	return target.args[0].value
}
