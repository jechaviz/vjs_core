module veloscript_core

import math

struct AtomicsAccess {
	array Value
	index int
}

struct AtomicsWaitableAccess {
	array  Value
	buffer Value
	index  int
}

fn (mut runtime Runtime) call_atomics_static(name string, args []Expr) !Value {
	mut values := runtime.eval_argument_values(args)!
	result, updated, wrote := runtime.atomics_static_values(name, values)!
	if wrote && args.len > 0 && args[0].kind == .identifier {
		runtime.assign_name(args[0].value, updated)
	}
	return result
}

fn (mut runtime Runtime) call_atomics_static_values(name string, values []Value) !Value {
	runtime.clear_last_call_this_update()
	result, updated, wrote := runtime.atomics_static_values(name, values)!
	if wrote {
		runtime.last_call_this_updated = true
		runtime.last_call_this_value = updated
	}
	return result
}

fn (mut runtime Runtime) atomics_static_values(name string, values []Value) !(Value, Value, bool) {
	return match name {
		'isLockFree' { runtime.atomics_is_lock_free(values)!, undefined_value(), false }
		'load' { runtime.atomics_load(values)!, undefined_value(), false }
		'store' { runtime.atomics_store(values)! }
		'add' { runtime.atomics_binary_update(values, '+')! }
		'sub' { runtime.atomics_binary_update(values, '-')! }
		'and' { runtime.atomics_binary_update(values, '&')! }
		'or' { runtime.atomics_binary_update(values, '|')! }
		'xor' { runtime.atomics_binary_update(values, '^')! }
		'exchange' { runtime.atomics_exchange(values)! }
		'compareExchange' { runtime.atomics_compare_exchange(values)! }
		'notify' { runtime.atomics_notify(values)!, undefined_value(), false }
		'pause' { runtime.atomics_pause(values)!, undefined_value(), false }
		'wait' { runtime.atomics_wait(values)!, undefined_value(), false }
		'waitAsync' { runtime.atomics_wait_async(values)!, undefined_value(), false }
		else { error('unsupported Atomics.${name}') }
	}
}

fn atomics_writes(name string) bool {
	return match name {
		'add', 'and', 'compareExchange', 'exchange', 'or', 'store', 'sub', 'xor' { true }
		else { false }
	}
}

fn (mut runtime Runtime) atomics_is_lock_free(values []Value) !Value {
	number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	size := if is_nan_number(number) || !is_finite_number(number) { 0 } else { int(number) }
	return bool_value(match size {
		1, 2, 4, 8 { true }
		else { false }
	})
}

fn (mut runtime Runtime) atomics_load(values []Value) !Value {
	access := runtime.atomics_array_access(values, false)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_current_index_value(access.array, access.index)
}

fn (mut runtime Runtime) atomics_store(values []Value) !(Value, Value, bool) {
	access := runtime.atomics_array_access(values, true)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	coerced, returned := runtime.atomics_store_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	updated := runtime.typed_array_set_current_index(access.array, access.index, coerced)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	buffer := runtime.typed_array_backing_buffer(access.array) or {
		typed_array_buffer_value(access.array)
	}
	runtime.release_test262_agent_spinners(buffer, access.index)
	return returned, updated, true
}

fn (mut runtime Runtime) atomics_binary_update(values []Value, op string) !(Value, Value, bool) {
	access := runtime.atomics_array_access(values, true)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	old := runtime.typed_array_current_index_value(access.array, access.index)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	delta := runtime.atomics_coerce_operand_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	next := atomics_updated_element(access.array, old, delta, op)!
	updated := runtime.typed_array_set_current_index(access.array, access.index, next)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	return old, updated, true
}

fn (mut runtime Runtime) atomics_exchange(values []Value) !(Value, Value, bool) {
	access := runtime.atomics_array_access(values, true)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	old := runtime.typed_array_current_index_value(access.array, access.index)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	next := runtime.atomics_coerce_stored_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	updated := runtime.typed_array_set_current_index(access.array, access.index, next)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	return old, updated, true
}

fn (mut runtime Runtime) atomics_compare_exchange(values []Value) !(Value, Value, bool) {
	access := runtime.atomics_array_access(values, true)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	old := runtime.typed_array_current_index_value(access.array, access.index)!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	expected := runtime.atomics_coerce_stored_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	replacement := runtime.atomics_coerce_stored_value(access.array, atomics_value_arg(values, 3))!
	if runtime.throwing {
		return undefined_value(), undefined_value(), false
	}
	if strict_equal(old, expected) {
		updated := runtime.typed_array_set_current_index(access.array, access.index, replacement)!
		if runtime.throwing {
			return undefined_value(), undefined_value(), false
		}
		return old, updated, true
	}
	return old, access.array, false
}

fn (mut runtime Runtime) atomics_array_access(values []Value, write bool) !AtomicsAccess {
	if values.len == 0 || !is_typed_array_value(values[0]) || !atomics_supports_array(values[0]) {
		runtime.throw_type_error('Atomics requires an integer typed array')
		return AtomicsAccess{}
	}
	array := values[0]
	buffer := runtime.typed_array_backing_buffer(array) or { typed_array_buffer_value(array) }
	if runtime.array_buffer_is_detached(buffer) {
		runtime.throw_type_error('ArrayBuffer is detached')
		return AtomicsAccess{}
	}
	if write && array_buffer_immutable(buffer) {
		runtime.throw_type_error('Atomics cannot write to an immutable ArrayBuffer')
		return AtomicsAccess{}
	}
	length := runtime.typed_array_current_length(array)
	index_value := if values.len > 1 { values[1] } else { undefined_value() }
	index := runtime.to_index_value(index_value, 'Atomics index')!
	if runtime.throwing {
		return AtomicsAccess{}
	}
	if index >= length {
		runtime.throw_js_error('RangeError', 'Atomics index out of range')
		return AtomicsAccess{}
	}
	return AtomicsAccess{
		array: array
		index: index
	}
}

fn atomics_supports_array(value Value) bool {
	return match value.text {
		'Int8Array', 'Uint8Array', 'Int16Array', 'Uint16Array', 'Int32Array', 'Uint32Array',
		'BigInt64Array', 'BigUint64Array' {
			true
		}
		else {
			false
		}
	}
}

fn atomics_value_arg(values []Value, index int) Value {
	if values.len <= index {
		return undefined_value()
	}
	return values[index]
}

fn (mut runtime Runtime) atomics_pause(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined {
		return undefined_value()
	}
	if values[0].kind != .number || !is_integer_number(values[0].number) {
		return runtime.throw_type_error('Atomics.pause iterationNumber must be an integral Number')
	}
	return undefined_value()
}

fn (mut runtime Runtime) atomics_notify(values []Value) !Value {
	access := runtime.atomics_waitable_access(values, false)!
	if runtime.throwing {
		return undefined_value()
	}
	count := runtime.atomics_notify_count(values)!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_shared_array_buffer_value(access.buffer) {
		return number_value(0)
	}
	return number_value(runtime.notify_test262_agent_waiters(access.buffer, access.index, count))
}

fn (mut runtime Runtime) atomics_wait(values []Value) !Value {
	access := runtime.atomics_waitable_access(values, true)!
	if runtime.throwing {
		return undefined_value()
	}
	expected := runtime.atomics_wait_expected_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value()
	}
	timeout := runtime.atomics_wait_timeout(values)!
	if runtime.throwing {
		return undefined_value()
	}
	current := runtime.typed_array_current_index_value(access.array, access.index)!
	if runtime.throwing {
		return undefined_value()
	}
	if !strict_equal(current, expected) {
		return string_value('not-equal')
	}
	if !runtime.policy.atomics_can_block && runtime.test262_agent_worker_depth == 0 {
		return runtime.throw_type_error('Atomics.wait cannot suspend on this agent')
	}
	if timeout == 0 {
		return string_value('timed-out')
	}
	if runtime.test262_agent_worker_depth > 0 {
		return runtime.register_test262_agent_waiter(access.buffer, access.index, timeout)
	}
	if runtime.policy.atomics_can_block && is_finite_number(timeout) {
		return string_value('timed-out')
	}
	return runtime.throw_type_error('Atomics.wait cannot suspend on this agent')
}

fn (mut runtime Runtime) atomics_wait_async(values []Value) !Value {
	access := runtime.atomics_waitable_access(values, true)!
	if runtime.throwing {
		return undefined_value()
	}
	expected := runtime.atomics_wait_expected_value(access.array, atomics_value_arg(values, 2))!
	if runtime.throwing {
		return undefined_value()
	}
	timeout := runtime.atomics_wait_timeout(values)!
	if runtime.throwing {
		return undefined_value()
	}
	current := runtime.typed_array_current_index_value(access.array, access.index)!
	if runtime.throwing {
		return undefined_value()
	}
	if !strict_equal(current, expected) {
		return atomics_wait_async_result(false, string_value('not-equal'))
	}
	if timeout == 0 {
		return atomics_wait_async_result(false, string_value('timed-out'))
	}
	promise_constructor := runtime.lookup('Promise') or { builtin_promise_constructor() }
	promise := runtime.promise_resolve_value_with_constructor(string_value('timed-out'),
		promise_constructor)!
	return atomics_wait_async_result(true, promise)
}

fn (mut runtime Runtime) atomics_waitable_access(values []Value, require_shared bool) !AtomicsWaitableAccess {
	if values.len == 0 || !is_typed_array_value(values[0])
		|| !atomics_supports_waitable_array(values[0]) {
		runtime.throw_type_error('Atomics requires an Int32Array or BigInt64Array')
		return AtomicsWaitableAccess{}
	}
	array := values[0]
	buffer := runtime.typed_array_backing_buffer(array) or { typed_array_buffer_value(array) }
	if runtime.array_buffer_is_detached(buffer) {
		runtime.throw_type_error('ArrayBuffer is detached')
		return AtomicsWaitableAccess{}
	}
	if require_shared && !is_shared_array_buffer_value(buffer) {
		runtime.throw_type_error('Atomics requires a shared typed array')
		return AtomicsWaitableAccess{}
	}
	length := runtime.typed_array_current_length(array)
	index_value := if values.len > 1 { values[1] } else { undefined_value() }
	index := runtime.to_index_value(index_value, 'Atomics index')!
	if runtime.throwing {
		return AtomicsWaitableAccess{}
	}
	if index >= length {
		runtime.throw_js_error('RangeError', 'Atomics index out of range')
		return AtomicsWaitableAccess{}
	}
	return AtomicsWaitableAccess{
		array:  array
		buffer: buffer
		index:  index
	}
}

fn atomics_supports_waitable_array(value Value) bool {
	return value.text == 'Int32Array' || value.text == 'BigInt64Array'
}

fn (mut runtime Runtime) atomics_notify_count(values []Value) !int {
	if values.len <= 2 || values[2].kind == .undefined {
		return 2147483647
	}
	number := runtime.to_number_value(values[2])!
	if runtime.throwing {
		return 0
	}
	if is_nan_number(number) || number <= 0 {
		return 0
	}
	if !is_finite_number(number) || number > 2147483647.0 {
		return 2147483647
	}
	return int(number)
}

fn (mut runtime Runtime) atomics_wait_expected_value(array Value, value Value) !Value {
	if array.text == 'BigInt64Array' {
		bigint := runtime.to_bigint_value(value)!
		if runtime.throwing {
			return undefined_value()
		}
		return typed_array_element(array.text, bigint)!
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return typed_array_element(array.text, number_value(number))!
}

fn (mut runtime Runtime) atomics_wait_timeout(values []Value) !f64 {
	if values.len <= 3 || values[3].kind == .undefined {
		return math.inf(1)
	}
	number := runtime.to_number_value(values[3])!
	if runtime.throwing {
		return 0
	}
	if is_nan_number(number) {
		return math.inf(1)
	}
	if number <= 0 {
		return 0
	}
	return number
}

fn atomics_wait_async_result(async bool, value Value) Value {
	return object_value({
		'async': bool_value(async)
		'value': value
	})
}

fn (mut runtime Runtime) atomics_coerce_stored_value(array Value, value Value) !Value {
	operand := runtime.atomics_coerce_operand_value(array, value)!
	if runtime.throwing {
		return undefined_value()
	}
	return typed_array_element(array.text, operand)!
}

fn (mut runtime Runtime) atomics_store_value(array Value, value Value) !(Value, Value) {
	if is_bigint_typed_array_constructor(array.text) {
		bigint := runtime.to_bigint_value(value)!
		if runtime.throwing {
			return undefined_value(), undefined_value()
		}
		return typed_array_element(array.text, bigint)!, bigint
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value(), undefined_value()
	}
	integer := atomics_to_integer_or_infinity(number)
	return typed_array_element(array.text, number_value(integer))!, number_value(integer)
}

fn (mut runtime Runtime) atomics_coerce_operand_value(array Value, value Value) !Value {
	if is_bigint_typed_array_constructor(array.text) {
		return runtime.to_bigint_value(value)
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(number)
}

fn atomics_to_integer_or_infinity(number f64) f64 {
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return number
	}
	return math.trunc(number)
}

fn atomics_updated_element(array Value, old Value, delta Value, op string) !Value {
	next := if is_bigint_typed_array_constructor(array.text) {
		atomics_bigint_updated_element(array.text, old, delta, op)!
	} else {
		atomics_number_updated_element(old, delta, op)!
	}
	return typed_array_element(array.text, next)!
}

fn atomics_number_updated_element(old Value, delta Value, op string) !Value {
	return match op {
		'+' { number_value(to_number(old) + to_number(delta)) }
		'-' { number_value(to_number(old) - to_number(delta)) }
		'&', '|', '^' { bitwise_binary_values(op, old, delta)! }
		else { error('unsupported Atomics update ${op}') }
	}
}

fn atomics_bigint_updated_element(array_name string, old Value, delta Value, op string) !Value {
	old_raw := bigint_to_u64_wrapped(old)!
	delta_raw := bigint_to_u64_wrapped(delta)!
	next_raw := match op {
		'+' { old_raw + delta_raw }
		'-' { old_raw - delta_raw }
		'&' { old_raw & delta_raw }
		'|' { old_raw | delta_raw }
		'^' { old_raw ^ delta_raw }
		else { return error('unsupported Atomics BigInt update ${op}') }
	}

	if array_name == 'BigUint64Array' {
		return bigint_value(next_raw.str())
	}
	return bigint_from_signed_u64(next_raw)
}
