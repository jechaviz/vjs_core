module veloscript_core

fn (mut runtime Runtime) call_atomics_static(name string, args []Expr) !Value {
	mut values := runtime.eval_argument_values(args)!
	result, updated := atomics_static_values(name, values)!
	if atomics_writes(name) && args.len > 0 && args[0].kind == .identifier {
		runtime.assign_name(args[0].value, updated)
	}
	return result
}

fn call_atomics_static_values(name string, values []Value) !Value {
	result, _ := atomics_static_values(name, values)!
	return result
}

fn atomics_static_values(name string, values []Value) !(Value, Value) {
	return match name {
		'isLockFree' { atomics_is_lock_free(values), undefined_value() }
		'load' { atomics_load(values)!, undefined_value() }
		'store' { atomics_store(values)! }
		'add' { atomics_binary_update(values, '+')! }
		'sub' { atomics_binary_update(values, '-')! }
		'and' { atomics_binary_update(values, '&')! }
		'or' { atomics_binary_update(values, '|')! }
		'xor' { atomics_binary_update(values, '^')! }
		'exchange' { atomics_exchange(values)! }
		'compareExchange' { atomics_compare_exchange(values)! }
		else { error('unsupported Atomics.${name}') }
	}
}

fn atomics_writes(name string) bool {
	return name in ['add', 'and', 'compareExchange', 'exchange', 'or', 'store', 'sub', 'xor']
}

fn atomics_is_lock_free(values []Value) Value {
	size := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	return bool_value(size in [1, 2, 4, 8])
}

fn atomics_load(values []Value) !Value {
	array, index := atomics_array_index(values)!
	return array.items[index]
}

fn atomics_store(values []Value) !(Value, Value) {
	array, index := atomics_array_index(values)!
	coerced := typed_array_element(array.text, atomics_value_arg(values, 2)!)!
	return coerced, typed_array_with_item(array, index, coerced)
}

fn atomics_binary_update(values []Value, op string) !(Value, Value) {
	array, index := atomics_array_index(values)!
	old := array.items[index]
	delta := atomics_value_arg(values, 2)!
	next := match op {
		'+' { number_value(to_number(old) + to_number(delta)) }
		'-' { number_value(to_number(old) - to_number(delta)) }
		'&', '|', '^' { bitwise_binary_values(op, old, delta)! }
		else { return error('unsupported Atomics update ${op}') }
	}
	updated := typed_array_with_item(array, index, typed_array_element(array.text, next)!)
	return old, updated
}

fn atomics_exchange(values []Value) !(Value, Value) {
	array, index := atomics_array_index(values)!
	old := array.items[index]
	next := typed_array_element(array.text, atomics_value_arg(values, 2)!)!
	return old, typed_array_with_item(array, index, next)
}

fn atomics_compare_exchange(values []Value) !(Value, Value) {
	array, index := atomics_array_index(values)!
	old := array.items[index]
	expected := typed_array_element(array.text, atomics_value_arg(values, 2)!)!
	replacement := typed_array_element(array.text, atomics_value_arg(values, 3)!)!
	if strict_equal(old, expected) {
		return old, typed_array_with_item(array, index, replacement)
	}
	return old, array
}

fn atomics_array_index(values []Value) !(Value, int) {
	if values.len < 2 || !is_typed_array_value(values[0]) || !atomics_supports_array(values[0]) {
		return error('Atomics requires an integer typed array')
	}
	index := int(to_number(values[1]))
	if index < 0 || index >= values[0].items.len {
		return error('Atomics index out of range')
	}
	return values[0], index
}

fn atomics_supports_array(value Value) bool {
	return value.text in ['Int8Array', 'Uint8Array', 'Int16Array', 'Uint16Array', 'Int32Array',
		'Uint32Array']
}

fn atomics_value_arg(values []Value, index int) !Value {
	if values.len <= index {
		return error('Atomics value argument missing')
	}
	return values[index]
}

fn typed_array_with_item(array Value, index int, value Value) Value {
	mut items := array.items.clone()
	items[index] = value
	return typed_array_value(array.text, items)
}
