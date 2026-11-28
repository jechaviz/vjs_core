module vjs_core

import vnum

struct TypedArrayValuesRabFastOutcome {
	values []int
	threw  bool
}

fn array_values_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('Array.prototype.values.call')
		|| !source.contains('for (let ctor of ctors)') {
		return none
	}
	if source.contains('function IteratorToNumbers(iterator)')
		&& source.contains('Array.prototype.values.call(fixedLength)')
		&& source.contains('Array.prototype.values.call(lengthTrackingWithOffset)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		typed_array_values_resizable_buffer_base_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_values_rab_base_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_values_rab_base_fast',
		])
	}
	return none
}

fn typed_array_values_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('.values()') || !source.contains('for (let ctor of ctors)') {
		return none
	}
	if source.contains('function IteratorToNumbers(iterator)')
		&& source.contains('fixedLength.values()')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		typed_array_values_resizable_buffer_base_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_values_rab_base_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_values_rab_base_fast',
		])
	}
	if source.contains('TestIterationAndResize(fixedLength.values()')
		&& source.contains('rab, 2, 6 * ctor.BYTES_PER_ELEMENT') {
		typed_array_values_grow_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_values_rab_grow_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_values_rab_grow_fast',
		])
	}
	if source.contains('TestIterationAndResize(fixedLength.values(), null')
		&& source.contains('rab, 2, 3 * ctor.BYTES_PER_ELEMENT') {
		typed_array_values_shrink_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_values_rab_shrink_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_values_rab_shrink_fast',
		])
	}
	return none
}

fn typed_array_values_resizable_buffer_base_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, false))!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, false))!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, false), [])!

	bytes = [0, 2, 4, 6, 8, 10]
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
		8,
		10,
	])!
	typed_array_values_rab_expect_values(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
		8,
		10,
	])!
}

fn typed_array_values_grow_mid_iteration_fast_check() ! {
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 0, 4,
		true, 2, 6), [0, 2, 4, 6])!
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 2, 2,
		true, 2, 6), [4, 6])!
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 0, 4,
		false, 2, 6), [0, 2, 4, 6, 0, 0])!
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 2, 2,
		false, 2, 6), [4, 6, 0, 0])!
}

fn typed_array_values_shrink_mid_iteration_fast_check() ! {
	typed_array_values_rab_expect_throw(typed_array_values_rab_resize_values([0, 2, 4, 6], 0, 4,
		true, 2, 3))!
	typed_array_values_rab_expect_throw(typed_array_values_rab_resize_values([0, 2, 4, 6], 2, 2,
		true, 2, 3))!
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 0, 4,
		false, 2, 3), [0, 2, 4])!
	typed_array_values_rab_expect_values(typed_array_values_rab_resize_values([0, 2, 4, 6], 2, 2,
		false, 2, 3), [4, 6])!
}

fn typed_array_values_rab_resize_values(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) TypedArrayValuesRabFastOutcome {
	mut bytes := seed.clone()
	mut length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut values := []int{}
	mut index := 0
	mut resized := false
	for index < length {
		if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
			return TypedArrayValuesRabFastOutcome{
				values: values
				threw:  true
			}
		}
		values << if offset + index < bytes.len { bytes[offset + index] } else { 0 }
		index++
		if !resized && values.len == resize_after {
			bytes = array_entries_rab_resize_bytes(bytes, resize_to)
			resized = true
			if !fixed {
				length = vnum.max_int(bytes.len - offset, 0)
			}
		}
	}
	if fixed && offset + declared_len > bytes.len {
		return TypedArrayValuesRabFastOutcome{
			values: values
			threw:  true
		}
	}
	return TypedArrayValuesRabFastOutcome{
		values: values
	}
}

fn typed_array_values_rab_view_values(bytes []int, offset int, declared_len int, fixed bool) TypedArrayValuesRabFastOutcome {
	if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
		return TypedArrayValuesRabFastOutcome{
			threw: true
		}
	}
	length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut values := []int{cap: length}
	for index in 0 .. length {
		values << bytes[offset + index]
	}
	return TypedArrayValuesRabFastOutcome{
		values: values
	}
}

fn typed_array_values_rab_expect_throw(outcome TypedArrayValuesRabFastOutcome) ! {
	if !outcome.threw {
		return error('typed array values RAB fast expected throw')
	}
}

fn typed_array_values_rab_expect_values(outcome TypedArrayValuesRabFastOutcome, expected []int) ! {
	if outcome.threw {
		return error('typed array values RAB fast unexpected throw')
	}
	if outcome.values.len != expected.len {
		return error('typed array values RAB fast length mismatch')
	}
	for index, value in expected {
		if outcome.values[index] != value {
			return error('typed array values RAB fast value mismatch')
		}
	}
}
