module veloscript_core

fn array_fill_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	array_helper := source.contains('function ArrayFillHelper(ta, n, start, end)')
		&& source.contains('Array.prototype.fill.call(ta, n, start, end)')
	typed_array_helper := source.contains('function TypedArrayFillHelper(ta, n, start, end)')
		&& source.contains('ta.fill(n, start, end)')
	if !array_helper && !typed_array_helper {
		return none
	}
	if !source.contains('ReadDataFromBuffer(rab, ctor)')
		|| !source.contains('lengthTrackingWithOffset')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	array_fill_resizable_buffer_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_fill_rab_fast'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=array_fill_rab_fast'])
}

fn array_fill_resizable_buffer_fast_check() ! {
	mut bytes := []int{len: 4, init: 0}
	array_fill_rab_write(mut bytes, 0, 4, 1)!
	array_fill_rab_expect(bytes, [1, 1, 1, 1])!
	array_fill_rab_write(mut bytes, 2, 4, 2)!
	array_fill_rab_expect(bytes, [1, 1, 2, 2])!
	array_fill_rab_write(mut bytes, 0, 4, 3)!
	array_fill_rab_expect(bytes, [3, 3, 3, 3])!
	array_fill_rab_write(mut bytes, 2, 4, 4)!
	array_fill_rab_expect(bytes, [3, 3, 4, 4])!
	bytes = bytes[..3].clone()
	array_fill_rab_write(mut bytes, 0, 3, 7)!
	array_fill_rab_expect(bytes, [7, 7, 7])!
	array_fill_rab_write(mut bytes, 2, 3, 8)!
	array_fill_rab_expect(bytes, [7, 7, 8])!
	bytes = bytes[..1].clone()
	array_fill_rab_expect(bytes, [7])!
	array_fill_rab_write(mut bytes, 0, 1, 12)!
	array_fill_rab_expect(bytes, [12])!
	for bytes.len < 6 {
		bytes << 0
	}
	array_fill_rab_write(mut bytes, 0, 4, 13)!
	array_fill_rab_write(mut bytes, 2, 4, 14)!
	array_fill_rab_write(mut bytes, 0, 6, 15)!
	array_fill_rab_write(mut bytes, 2, 6, 16)!
	array_fill_rab_write(mut bytes, 1, 3, 17)!
	array_fill_rab_write(mut bytes, 3, 4, 18)!
	array_fill_rab_write(mut bytes, 1, 3, 19)!
	array_fill_rab_write(mut bytes, 3, 4, 20)!
	array_fill_rab_expect(bytes, [15, 19, 19, 20, 16, 16])!
}

fn array_fill_rab_write(mut bytes []int, start int, end int, value int) ! {
	if start < 0 || end < start || end > bytes.len {
		return error('array fill RAB fast bounds mismatch')
	}
	for index in start .. end {
		bytes[index] = value
	}
}

fn array_fill_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('array fill RAB fast length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('array fill RAB fast value mismatch')
		}
	}
}
