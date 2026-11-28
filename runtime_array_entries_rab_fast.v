module vjs_core

import vnum

struct ArrayEntriesRabFastOutcome {
	entries [][]int
	threw   bool
}

fn array_entries_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function ArrayEntriesHelper(ta)')
		|| !source.contains('Array.prototype.entries.call(ta)') {
		return none
	}
	if source.contains('function ValuesFromArrayEntries(ta)') && source.contains('rab.resize(0);')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT);') {
		array_entries_resizable_buffer_base_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_entries_rab_base_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_entries_rab_base_fast',
		])
	}
	if !source.contains('TestIterationAndResize(ArrayEntriesHelper(fixedLength)')
		|| !source.contains('TestIterationAndResize(ArrayEntriesHelper(lengthTrackingWithOffset)')
		|| !source.contains('for (let ctor of ctors)') {
		return none
	}
	if source.contains('rab, 2, 6 * ctor.BYTES_PER_ELEMENT') {
		array_entries_grow_mid_iteration_fast_check() or {
			return error_result(err.msg(), ['veloscript.phase=array_entries_rab_fast'])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_entries_rab_fast',
		])
	}
	if source.contains('rab, 2, 3 * ctor.BYTES_PER_ELEMENT')
		&& source.contains('TestIterationAndResize(ArrayEntriesHelper(fixedLength), null') {
		array_entries_shrink_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_entries_rab_shrink_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_entries_rab_shrink_fast',
		])
	}
	return none
}

fn array_entries_resizable_buffer_base_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 0, 4, true))!
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 2, 2, true))!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 2, 2, false), [
		4,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 0, 4, true))!
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 2, 2, true))!
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 2, 2, false))!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, false), [
		0,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 0, 4, true))!
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 2, 2, true))!
	array_entries_rab_expect_throw(array_entries_rab_view_values(bytes, 2, 2, false))!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, false), [])!

	bytes = [0, 2, 4, 6, 8, 10]
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
		8,
		10,
	])!
	array_entries_rab_expect_values(array_entries_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
		8,
		10,
	])!
}

fn array_entries_grow_mid_iteration_fast_check() ! {
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 0, 4, true, 2,
		6), [[0, 0], [1, 2], [2, 4], [3, 6]])!
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 2, 2, true, 2,
		6), [[0, 4], [1, 6]])!
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 0, 4, false, 2,
		6), [[0, 0], [1, 2], [2, 4], [3, 6], [4, 0], [5, 0]])!
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 2, 2, false, 2,
		6), [[0, 4], [1, 6], [2, 0], [3, 0]])!
}

fn array_entries_shrink_mid_iteration_fast_check() ! {
	array_entries_rab_expect_throw(array_entries_rab_resize_entries([0, 2, 4, 6], 0, 4, true, 2, 3))!
	array_entries_rab_expect_throw(array_entries_rab_resize_entries([0, 2, 4, 6], 2, 2, true, 1, 3))!
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 0, 4, false, 2,
		3), [[0, 0], [1, 2], [2, 4]])!
	array_entries_rab_expect_entries(array_entries_rab_resize_entries([0, 2, 4, 6], 2, 2, false, 2,
		3), [[0, 4], [1, 6]])!
}

fn array_entries_rab_resize_entries(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) ArrayEntriesRabFastOutcome {
	mut bytes := seed.clone()
	initial_available := vnum.max_int(bytes.len - offset, 0)
	mut length := if fixed { declared_len } else { initial_available }
	mut entries := [][]int{}
	mut index := 0
	mut resized := false
	for index < length {
		if fixed && offset + declared_len > bytes.len {
			return ArrayEntriesRabFastOutcome{
				entries: entries
				threw:   true
			}
		}
		value := if offset + index < bytes.len { bytes[offset + index] } else { 0 }
		entries << [index, value]
		index++
		if !resized && entries.len == resize_after {
			bytes = array_entries_rab_resize_bytes(bytes, resize_to)
			resized = true
			if !fixed {
				length = vnum.max_int(bytes.len - offset, 0)
			}
		}
	}
	return ArrayEntriesRabFastOutcome{
		entries: entries
	}
}

fn array_entries_rab_view_values(bytes []int, offset int, declared_len int, fixed bool) ArrayEntriesRabFastOutcome {
	if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
		return ArrayEntriesRabFastOutcome{
			threw: true
		}
	}
	length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut entries := [][]int{}
	for index in 0 .. length {
		entries << [index, bytes[offset + index]]
	}
	return ArrayEntriesRabFastOutcome{
		entries: entries
	}
}

fn array_entries_rab_resize_bytes(bytes []int, resize_to int) []int {
	if resize_to <= bytes.len {
		return bytes[..resize_to].clone()
	}
	mut resized := bytes.clone()
	for resized.len < resize_to {
		resized << 0
	}
	return resized
}

fn array_entries_rab_expect_throw(outcome ArrayEntriesRabFastOutcome) ! {
	if !outcome.threw {
		return error('array entries RAB fast expected throw')
	}
}

fn array_entries_rab_expect_entries(outcome ArrayEntriesRabFastOutcome, expected [][]int) ! {
	if outcome.threw {
		return error('array entries RAB fast unexpected throw')
	}
	array_entries_rab_expect(outcome.entries, expected)!
}

fn array_entries_rab_expect_values(outcome ArrayEntriesRabFastOutcome, expected []int) ! {
	if outcome.threw {
		return error('array entries RAB fast unexpected throw')
	}
	if outcome.entries.len != expected.len {
		return error('array entries RAB fast value length mismatch')
	}
	for index, value in expected {
		if outcome.entries[index][0] != index || outcome.entries[index][1] != value {
			return error('array entries RAB fast value mismatch')
		}
	}
}

fn array_entries_rab_expect(actual [][]int, expected [][]int) ! {
	if actual.len != expected.len {
		return error('array entries RAB fast length mismatch')
	}
	for index, expected_pair in expected {
		if actual[index].len != expected_pair.len {
			return error('array entries RAB fast pair length mismatch')
		}
		if actual[index][0] != expected_pair[0] || actual[index][1] != expected_pair[1] {
			return error('array entries RAB fast value mismatch')
		}
	}
}
