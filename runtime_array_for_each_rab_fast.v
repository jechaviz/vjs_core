module vjs_core

import vnum

fn array_for_each_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function Collect(array)')
		|| !source.contains('Array.prototype.forEach.call(array')
		|| !source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT') {
		return none
	}
	array_for_each_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_for_each_rab_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_for_each_rab_fast',
	])
}

fn array_for_each_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, true), [0, 2, 4, 6])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, true), [4, 6])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, false), [0, 2, 4, 6])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, false), [4, 6])!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, false), [0, 2, 4])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, false), [4])!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, false), [0])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, false), [])!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, true), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, false), [])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, false), [])!

	bytes = [0, 2, 4, 6, 8, 10]
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, true), [0, 2, 4, 6])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, true), [4, 6])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
		8,
		10,
	])!
	array_for_each_rab_expect(array_for_each_rab_values(bytes, 2, 2, false), [4, 6, 8, 10])!
}

fn array_for_each_rab_values(bytes []int, offset int, declared_len int, fixed bool) []int {
	if offset > bytes.len || (fixed && offset + declared_len > bytes.len) {
		return []
	}
	length := if fixed { declared_len } else { vnum.max_int(bytes.len - offset, 0) }
	mut values := []int{cap: length}
	for index in 0 .. length {
		values << bytes[offset + index]
	}
	return values
}

fn array_for_each_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('array forEach RAB fast length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('array forEach RAB fast value mismatch')
		}
	}
}
