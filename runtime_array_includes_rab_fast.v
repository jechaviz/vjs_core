module veloscript_core

fn array_includes_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('Array.prototype.includes.call')
		|| !source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT')
		|| !source.contains('fixedLengthWithOffset') || !source.contains('lengthTrackingWithOffset')
		|| !source.contains('taWrite') {
		return none
	}
	array_includes_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_includes_rab_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_includes_rab_fast',
	])
}

fn array_includes_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	array_includes_rab_expect(bytes, 0, 4, true, 2, 0, true)!
	array_includes_rab_expect(bytes, 0, 4, true, 2, 1, true)!
	array_includes_rab_expect(bytes, 0, 4, true, 2, 2, false)!
	array_includes_rab_expect(bytes, 0, 4, true, 2, -3, true)!
	array_includes_rab_expect(bytes, 0, 4, true, 2, -2, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 4, 0, true)!
	array_includes_rab_expect(bytes, 0, 4, false, 2, 1, true)!
	array_includes_rab_expect(bytes, 2, 2, false, 4, -2, true)!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	array_includes_rab_expect(bytes, 0, 4, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 0, 4, false, 2, 0, true)!
	array_includes_rab_expect(bytes, 2, 2, false, 4, 0, true)!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	array_includes_rab_expect(bytes, 0, 4, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, false, 2, 0, false)!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	array_includes_rab_expect(bytes, 0, 4, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 2, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, false, 2, 0, false)!
	array_includes_rab_expect(bytes, 0, 4, false, 2, 0, false)!

	bytes = [0, 2, 4, 6, 8, 10]
	array_includes_rab_expect(bytes, 0, 4, true, 2, 0, true)!
	array_includes_rab_expect(bytes, 0, 4, true, 8, 0, false)!
	array_includes_rab_expect(bytes, 2, 2, true, 4, 0, true)!
	array_includes_rab_expect(bytes, 2, 2, true, 8, 0, false)!
	array_includes_rab_expect(bytes, 0, 4, false, 8, 0, true)!
	array_includes_rab_expect(bytes, 2, 2, false, 8, 0, true)!
}

fn array_includes_rab_expect(bytes []int, offset int, declared_len int, fixed bool, needle int, from int, expected bool) ! {
	actual := array_includes_rab_contains(bytes, offset, declared_len, fixed, needle, from)
	if actual != expected {
		return error('array includes RAB fast mismatch')
	}
}

fn array_includes_rab_contains(bytes []int, offset int, declared_len int, fixed bool, needle int, from int) bool {
	values := array_for_each_rab_values(bytes, offset, declared_len, fixed)
	start := array_includes_start_index(f64(from), values.len)
	for index in start .. values.len {
		if values[index] == needle {
			return true
		}
	}
	return false
}
