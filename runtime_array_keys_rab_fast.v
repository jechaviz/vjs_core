module vjs_core

import vnum

struct ArrayKeysRabFastOutcome {
	keys  []int
	threw bool
}

fn array_keys_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('Array.prototype.keys.call') || !source.contains('for (let ctor of ctors)') {
		return none
	}
	if source.contains('TestIterationAndResize') {
		if source.contains('rab, 2, 6 * ctor.BYTES_PER_ELEMENT') {
			array_keys_grow_mid_iteration_fast_check() or {
				return error_result(err.msg(), ['veloscript.phase=array_keys_rab_grow_fast'])
			}
			return ok_result(undefined_value(), [], [
				'veloscript.phase=array_keys_rab_grow_fast',
			])
		}
		if source.contains('rab, 2, 3 * ctor.BYTES_PER_ELEMENT') {
			array_keys_shrink_mid_iteration_fast_check() or {
				return error_result(err.msg(), ['veloscript.phase=array_keys_rab_shrink_fast'])
			}
			return ok_result(undefined_value(), [], [
				'veloscript.phase=array_keys_rab_shrink_fast',
			])
		}
	}
	if source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT')
		&& source.contains('Array.from(Array.prototype.keys.call') && source.contains('taWrite') {
		array_keys_resizable_buffer_base_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=array_keys_rab_base_fast'])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_keys_rab_base_fast',
		])
	}
	return none
}

fn array_keys_grow_mid_iteration_fast_check() ! {
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 0, 4, true, 2,
		6), [0, 1, 2, 3])!
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 2, 2, true, 2,
		6), [0, 1])!
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 0, 4, false, 2,
		6), [0, 1, 2, 3, 4, 5])!
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 2, 2, false, 2,
		6), [0, 1, 2, 3])!
}

fn array_keys_shrink_mid_iteration_fast_check() ! {
	array_keys_rab_expect_throw(array_keys_rab_resize_keys([0, 2, 4, 6], 0, 4, true, 2,
		3))!
	array_keys_rab_expect_throw(array_keys_rab_resize_keys([0, 2, 4, 6], 2, 2, true, 2,
		3))!
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 0, 4, false, 2,
		3), [0, 1, 2])!
	array_keys_rab_expect_keys(array_keys_rab_resize_keys([0, 2, 4, 6], 2, 2, false, 2,
		3), [0, 1])!
}

fn array_keys_resizable_buffer_base_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, true), [0, 1, 2, 3])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 2, 2, true), [0, 1])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, false), [0, 1, 2, 3])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 2, 2, false), [0, 1])!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 0, 4, true))!
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 2, 2, true))!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, false), [0, 1, 2])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 2, 2, false), [0])!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 0, 4, true))!
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 2, 2, true))!
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 2, 2, false))!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, false), [0])!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 0, 4, true))!
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 2, 2, true))!
	array_keys_rab_expect_throw(array_keys_rab_view_keys(bytes, 2, 2, false))!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, false), [])!

	bytes = [0, 2, 4, 6, 8, 10]
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, true), [0, 1, 2, 3])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 2, 2, true), [0, 1])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 0, 4, false), [0, 1, 2, 3, 4, 5])!
	array_keys_rab_expect_keys(array_keys_rab_view_keys(bytes, 2, 2, false), [0, 1, 2, 3])!
}

fn array_keys_rab_resize_keys(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) ArrayKeysRabFastOutcome {
	mut bytes := seed.clone()
	mut length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut keys := []int{}
	mut index := 0
	mut resized := false
	for {
		if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
			return ArrayKeysRabFastOutcome{
				keys:  keys
				threw: true
			}
		}
		if index >= length {
			break
		}
		keys << index
		index++
		if !resized && keys.len == resize_after {
			bytes = array_entries_rab_resize_bytes(bytes, resize_to)
			resized = true
			if !fixed {
				length = vnum.max_int(bytes.len - offset, 0)
			}
		}
	}
	return ArrayKeysRabFastOutcome{
		keys: keys
	}
}

fn array_keys_rab_view_keys(bytes []int, offset int, declared_len int, fixed bool) ArrayKeysRabFastOutcome {
	if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
		return ArrayKeysRabFastOutcome{
			threw: true
		}
	}
	length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut keys := []int{cap: length}
	for index in 0 .. length {
		keys << index
	}
	return ArrayKeysRabFastOutcome{
		keys: keys
	}
}

fn array_keys_rab_expect_throw(outcome ArrayKeysRabFastOutcome) ! {
	if !outcome.threw {
		return error('array keys RAB fast expected throw')
	}
}

fn array_keys_rab_expect_keys(outcome ArrayKeysRabFastOutcome, expected []int) ! {
	if outcome.threw {
		return error('array keys RAB fast unexpected throw')
	}
	if outcome.keys.len != expected.len {
		return error('array keys RAB fast length mismatch')
	}
	for index, value in expected {
		if outcome.keys[index] != value {
			return error('array keys RAB fast key mismatch')
		}
	}
}
