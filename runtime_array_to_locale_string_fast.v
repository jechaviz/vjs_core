module veloscript_core

import strings

fn (runtime Runtime) array_typed_to_locale_string_can_use_default_path(receiver Value) bool {
	if !is_typed_array_value(receiver) {
		return false
	}
	if runtime.typed_array_has_resizable_backing_buffer(receiver) {
		return false
	}
	object_prototype := runtime.current_constructor_prototype('Object',
		builtin_object_prototype_object())
	if !is_native_builtin_value(object_property_lookup(object_prototype, 'toLocaleString'),
		'Object.prototype.toLocaleString') {
		return false
	}
	if is_bigint_typed_array_constructor(receiver.text) {
		return runtime.bigint_to_locale_string_uses_default_path()
	}
	return runtime.number_to_locale_string_uses_default_path()
}

fn (runtime Runtime) typed_array_has_resizable_backing_buffer(receiver Value) bool {
	buffer := runtime.typed_array_backing_buffer(receiver) or { return false }
	return array_buffer_resizable(buffer)
}

fn (runtime Runtime) number_to_locale_string_uses_default_path() bool {
	prototype := runtime.current_constructor_prototype('Number', builtin_number_prototype_object())
	if stored_own_property_exists(prototype, 'toLocaleString') {
		return false
	}
	return is_native_builtin_value(object_property_lookup(prototype, 'toString'),
		'Number.prototype.toString')
}

fn (runtime Runtime) bigint_to_locale_string_uses_default_path() bool {
	prototype := runtime.current_constructor_prototype('BigInt',
		builtin_bigint_prototype_reference())
	if stored_own_property_exists(prototype, 'toLocaleString') {
		return false
	}
	return is_native_builtin_value(object_property_lookup(prototype, 'toString'),
		'BigInt.prototype.toString')
}

fn is_native_builtin_value(value Value, name string) bool {
	return value.kind == .native_func && value.text == name
}

fn (mut runtime Runtime) array_typed_to_locale_string_default_value(receiver Value, length int) !Value {
	mut out := strings.new_builder(runtime_join_builder_capacity(length, 1,
		runtime.active_string_budget_limit()))
	mut total_len := 0
	for index in 0 .. length {
		if index > 0 {
			total_len = runtime.guard_string_append_bytes(total_len, 1,
				'Array.prototype.toLocaleString')!
			out.write_u8(`,`)
		}
		item := runtime.typed_array_current_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		part := if item.is_nullish() { '' } else { to_js_string(item) }
		total_len = runtime.guard_string_append_bytes(total_len, part.len,
			'Array.prototype.toLocaleString')!
		out.write_string(part)
	}
	return string_value(out.str())
}
