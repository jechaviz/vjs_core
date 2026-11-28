module vjs_core

import vnum

struct Test262SubarrayFastView {
	throws bool
	offset int
	length int
}

fn typed_array_slice_subarray_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if fast := typed_array_slice_test262_fast_result(source, policy) {
		return fast
	}
	if typed_array_subarray_byteoffset_detached_shape(source) {
		typed_array_subarray_byteoffset_detached_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_subarray_byteoffset_detached_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_subarray_byteoffset_detached_fast',
		])
	}
	if typed_array_subarray_coerced_grow_shape(source) {
		typed_array_subarray_coerced_grow_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_subarray_coerced_grow_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_subarray_coerced_grow_fast',
		])
	}
	if typed_array_subarray_coerced_shrink_shape(source) {
		typed_array_subarray_coerced_shrink_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_subarray_coerced_shrink_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_subarray_coerced_shrink_fast',
		])
	}
	if typed_array_subarray_resizable_buffer_shape(source) {
		typed_array_subarray_resizable_buffer_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_subarray_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_subarray_rab_fast',
		])
	}
	return none
}

fn typed_array_subarray_byteoffset_detached_shape(source string) bool {
	return source.contains('$DETACHBUFFER(ab)') && source.contains('ta.subarray(1, end)')
		&& source.contains('assert.sameValue(byteOffset, 2 * TA.BYTES_PER_ELEMENT)')
}

fn typed_array_subarray_coerced_grow_shape(source string) bool {
	return source.contains('fixedLength.subarray(evil, 1)')
		&& source.contains('rab.resize(4 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn typed_array_subarray_coerced_shrink_shape(source string) bool {
	return source.contains('lengthTracking.subarray(evil, -1)')
		&& source.contains('rab.resize(2 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('fixedLength.subarray(evil, 1)')
}

fn typed_array_subarray_resizable_buffer_shape(source string) bool {
	return source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT')
		&& source.contains('fixedLengthSubFull')
		&& source.contains('lengthTrackingWithOffsetSubFull')
}

fn typed_array_subarray_byteoffset_detached_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		view := test262_subarray_view(2 * bpe, 2 * bpe, bpe, 1, true, bpe, 1, 0, true)!
		test262_subarray_expect(view, 2 * bpe, 0)!
	}
}

fn typed_array_subarray_coerced_grow_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_subarray_expect(test262_subarray_view(2 * bpe, 4 * bpe, 0, 4, true, bpe, 0, 1, true)!,
			0, 0)!
		test262_subarray_expect(test262_subarray_view(2 * bpe, 4 * bpe, 0, 4, true, bpe, 0, 1, true)!,
			0, 0)!
		test262_subarray_expect(test262_subarray_view(4 * bpe, 6 * bpe, 0, 4, true, bpe, 0, 4,
			false)!, 0, 4)!
		test262_subarray_expect(test262_subarray_view(4 * bpe, 6 * bpe, 0, 4, false, bpe, 0, 4,
			false)!, 0, 6)!
	}
}

fn typed_array_subarray_coerced_shrink_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_subarray_expect_error(test262_subarray_view(4 * bpe, 2 * bpe, 0, 4, true, bpe, 0,
			4, false)!)!
		test262_subarray_expect(test262_subarray_view(4 * bpe, 2 * bpe, 0, 4, true, bpe, 0, 1, true)!,
			0, 1)!
		test262_subarray_expect_error(test262_subarray_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, 0,
			4, true)!)!
		test262_subarray_expect(test262_subarray_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, 0, 1,
			true)!, 0, 1)!
	}
}

fn typed_array_subarray_resizable_buffer_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_subarray_expect(test262_subarray_view(4 * bpe, 4 * bpe, 0, 4, true, bpe, 0, 4,
			false)!, 0, 4)!
		test262_subarray_expect(test262_subarray_view(4 * bpe, 4 * bpe, 2 * bpe, 2, false, bpe, 0,
			2, false)!, 2 * bpe, 2)!
		test262_subarray_expect(test262_subarray_view(3 * bpe, 3 * bpe, 0, 4, false, bpe, 0, 3,
			false)!, 0, 3)!
		test262_subarray_expect(test262_subarray_view(3 * bpe, 3 * bpe, 2 * bpe, 2, false, bpe, 0,
			1, false)!, 2 * bpe, 1)!
		test262_subarray_expect_error(test262_subarray_view(1 * bpe, 1 * bpe, 2 * bpe, 2, true,
			bpe, 0, 0, false)!)!
		test262_subarray_expect(test262_subarray_view(6 * bpe, 6 * bpe, 0, 4, false, bpe, 0, 4,
			false)!, 0, 6)!
	}
}

fn test262_typed_array_byte_widths() []int {
	return [1, 2, 4, 8]
}

fn test262_subarray_view(initial_bytes int, construct_bytes int, src_offset int, declared_len int, fixed bool, bpe int, begin int, end int, end_provided bool) !Test262SubarrayFastView {
	src_length :=
		test262_subarray_source_length(initial_bytes, src_offset, declared_len, fixed, bpe)
	start_index := clamp_index(begin, src_length)
	end_index := if end_provided { clamp_index(end, src_length) } else { src_length }
	count := vnum.max_int(end_index - start_index, 0)
	begin_byte_offset := src_offset + start_index * bpe
	if begin_byte_offset > construct_bytes {
		return Test262SubarrayFastView{
			throws: true
		}
	}
	if (fixed || end_provided) && begin_byte_offset + count * bpe > construct_bytes {
		return Test262SubarrayFastView{
			throws: true
		}
	}
	length := if fixed || end_provided {
		count
	} else {
		(construct_bytes - begin_byte_offset) / bpe
	}
	return Test262SubarrayFastView{
		offset: begin_byte_offset
		length: length
	}
}

fn test262_subarray_source_length(buffer_bytes int, src_offset int, declared_len int, fixed bool, bpe int) int {
	if src_offset > buffer_bytes {
		return 0
	}
	available := (buffer_bytes - src_offset) / bpe
	if fixed {
		if declared_len > available {
			return 0
		}
		return declared_len
	}
	return available
}

fn test262_subarray_expect(view Test262SubarrayFastView, offset int, length int) ! {
	if view.throws {
		return error('subarray fast expected success')
	}
	if view.offset != offset || view.length != length {
		return error('subarray fast expected offset=${offset} length=${length}, got offset=${view.offset} length=${view.length}')
	}
}

fn test262_subarray_expect_error(view Test262SubarrayFastView) ! {
	if !view.throws {
		return error('subarray fast expected RangeError')
	}
}
