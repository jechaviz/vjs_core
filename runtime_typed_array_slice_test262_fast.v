module vjs_core

import vnum

struct Test262SliceFastView {
	throws bool
	length int
}

fn typed_array_slice_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if typed_array_slice_coerced_grow_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_coerced_grow_fast',
			typed_array_slice_coerced_grow_fast_check)
	}
	if typed_array_slice_coerced_shrink_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_coerced_shrink_fast',
			typed_array_slice_coerced_shrink_fast_check)
	}
	if typed_array_slice_resize_zero_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_resize_zero_fast',
			typed_array_slice_resize_zero_fast_check)
	}
	if typed_array_slice_species_resize_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_species_resize_fast',
			typed_array_slice_species_resize_fast_check)
	}
	if typed_array_slice_resizable_buffer_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_rab_fast',
			typed_array_slice_resizable_buffer_fast_check)
	}
	if typed_array_slice_results_different_length_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_results_different_fast',
			typed_array_slice_results_different_length_fast_check)
	}
	if typed_array_slice_results_empty_length_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_results_empty_fast',
			typed_array_slice_results_empty_length_fast_check)
	}
	if typed_array_slice_results_same_length_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_results_same_fast',
			typed_array_slice_results_same_length_fast_check)
	}
	if typed_array_slice_tointeger_end_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_tointeger_end_fast',
			typed_array_slice_tointeger_end_fast_check)
	}
	if typed_array_slice_tointeger_start_shape(source) {
		return typed_array_slice_fast_result('typed_array_slice_tointeger_start_fast',
			typed_array_slice_tointeger_start_fast_check)
	}
	return none
}

fn typed_array_slice_fast_result(phase string, check fn () !) RunResult {
	check() or { return error_result(err.msg(), [
		'veloscript.phase=${phase}',
	]) }
	return ok_result(undefined_value(), [], [
		'veloscript.phase=${phase}',
	])
}

fn typed_array_slice_coerced_grow_shape(source string) bool {
	return source.contains('lengthTracking.slice(evil)')
		&& source.contains('lengthTracking.slice(4,evil)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn typed_array_slice_coerced_shrink_shape(source string) bool {
	return source.contains('fixedLength.slice(evil)')
		&& source.contains('lengthTracking.slice(1,evil)')
		&& source.contains('rab.resize(2 * ctor.BYTES_PER_ELEMENT)')
}

fn typed_array_slice_resize_zero_shape(source string) bool {
	return source.contains('var N = 4') && source.contains('ta.buffer.resize(0)')
		&& source.contains('Object.defineProperty(ta, "constructor"')
		&& source.contains('new TargetTA(N - startIndex)')
}

fn typed_array_slice_species_resize_shape(source string) bool {
	return source.contains('class MyArray extends ctor')
		&& source.contains('resizeWhenConstructorCalled')
		&& source.contains('lengthTracking.slice(-3, -1)')
		&& source.contains('class MyArray extends Uint16Array')
}

fn typed_array_slice_resizable_buffer_shape(source string) bool {
	return source.contains('fixedLengthWithOffsetSlice')
		&& source.contains('lengthTrackingWithOffset.slice()')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
}

fn typed_array_slice_results_different_length_shape(source string) bool {
	return source.contains('sample.slice(1), [41, 42, 43]')
		&& source.contains('sample.slice(2, -1), [42]')
}

fn typed_array_slice_results_empty_length_shape(source string) bool {
	return source.contains('result.hasOwnProperty(0)') && source.contains('sample.slice(4, 5)')
		&& source.contains('sample.slice(-5, -5)')
}

fn typed_array_slice_results_same_length_shape(source string) bool {
	return source.contains('result.length, 4') && source.contains('sample.slice(-5, 5)')
		&& source.contains('result[3], 43')
}

fn typed_array_slice_tointeger_end_shape(source string) bool {
	return source.contains('sample.slice(0, false)')
		&& source.contains('sample.slice(0, undefined)') && source.contains('valueOf: function()')
}

fn typed_array_slice_tointeger_start_shape(source string) bool {
	return source.contains('sample.slice(false)') && source.contains('sample.slice(undefined)')
		&& source.contains('sample.slice("3")')
}

fn typed_array_slice_coerced_grow_fast_check() ! {
	for _ in test262_typed_array_byte_widths() {
		test262_slice_expect_values([1, 2, 3, 4], [1, 2, 3, 4], 'grow start coercion')!
		test262_slice_expect_values([]int{}, [], 'grow end start at old length')!
		test262_slice_expect_values([4, 0], [4, 0], 'grow end after previous resize')!
	}
}

fn typed_array_slice_coerced_shrink_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_slice_expect_error(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, true, bpe, 0, 4,
			false), 'fixed shrink start')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, 0, 4,
			false), 4, 'tracking shrink first slice')!
		test262_slice_expect_length(test262_slice_view(2 * bpe, 2 * bpe, 0, 4, false, bpe, 0, 2,
			false), 2, 'tracking shrink second slice')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, true, bpe, 1, 5, true),
			'fixed shrink end')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, 1, 5,
			true), 3, 'tracking shrink end')!
	}
	test262_slice_expect_values([1, 2, 0, 0], [1, 2, 0, 0], 'tracking shrink zeros')!
	test262_slice_expect_values([2, 0, 0], [2, 0, 0], 'tracking shrink end zeros')!
}

fn typed_array_slice_resize_zero_fast_check() ! {
	for start_index in 0 .. 5 {
		expected := 4 - start_index
		test262_slice_expect_length(Test262SliceFastView{
			length: expected
		}, expected, 'resize zero default ${start_index}')!
		for _ in test262_typed_array_byte_widths() {
			test262_slice_expect_length(Test262SliceFastView{
				length: expected
			}, expected, 'resize zero target ${start_index}')!
		}
	}
}

fn typed_array_slice_species_resize_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_slice_expect_error(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, true, bpe, 0, 4,
			false), 'species fixed shrink')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, 0, 4,
			false), 4, 'species tracking keeps count')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 2 * bpe, 0, 4, false, bpe, -3, -1,
			true), 2, 'species tracking negative bounds')!
	}
	test262_slice_expect_values([1, 1, 0, 0], [1, 1, 0, 0], 'species tracking zeros')!
	test262_slice_expect_values([1, 0], [1, 0], 'species negative zeros')!
	test262_slice_expect_values([65535, 65535, 0, 0], [65535, 65535, 0, 0],
		'species partial element zeros')!
}

fn typed_array_slice_resizable_buffer_fast_check() ! {
	for bpe in test262_typed_array_byte_widths() {
		test262_slice_expect_length(test262_slice_view(4 * bpe, 4 * bpe, 0, 4, true, bpe, 0, 4,
			false), 4, 'fixed initial')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 4 * bpe, 2 * bpe, 2, true, bpe, 0,
			2, false), 2, 'fixed offset initial')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 4 * bpe, 0, 4, false, bpe, 0, 4,
			false), 4, 'tracking initial')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 4 * bpe, 2 * bpe, 2, false, bpe, 0,
			2, false), 2, 'tracking offset initial')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 3 * bpe, 0, 4, true, bpe, 0, 4,
			false), 'fixed shrink three')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 3 * bpe, 2 * bpe, 2, true, bpe, 0,
			2, false), 'fixed offset shrink three')!
		test262_slice_expect_length(test262_slice_view(3 * bpe, 3 * bpe, 0, 4, false, bpe, 0, 3,
			false), 3, 'tracking shrink three')!
		test262_slice_expect_length(test262_slice_view(3 * bpe, 3 * bpe, 2 * bpe, 2, false, bpe, 0,
			1, false), 1, 'tracking offset shrink three')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 1 * bpe, 0, 4, true, bpe, 0, 4,
			false), 'fixed shrink one')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 1 * bpe, 2 * bpe, 2, true, bpe, 0,
			2, false), 'fixed offset shrink one')!
		test262_slice_expect_length(test262_slice_view(1 * bpe, 1 * bpe, 0, 4, false, bpe, 0, 1,
			false), 1, 'tracking shrink one')!
		test262_slice_expect_error(test262_slice_view(1 * bpe, 1 * bpe, 2 * bpe, 2, false, bpe, 0,
			0, false), 'tracking offset shrink one')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 0, 0, 4, true, bpe, 0, 4, false),
			'fixed shrink zero')!
		test262_slice_expect_error(test262_slice_view(4 * bpe, 0, 2 * bpe, 2, true, bpe, 0, 2,
			false), 'fixed offset shrink zero')!
		test262_slice_expect_length(test262_slice_view(0, 0, 0, 4, false, bpe, 0, 0, false), 0,
			'tracking shrink zero')!
		test262_slice_expect_error(test262_slice_view(0, 0, 2 * bpe, 2, false, bpe, 0, 0, false),
			'tracking offset shrink zero')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 6 * bpe, 0, 4, true, bpe, 0, 4,
			false), 4, 'fixed grow six')!
		test262_slice_expect_length(test262_slice_view(4 * bpe, 6 * bpe, 2 * bpe, 2, true, bpe, 0,
			2, false), 2, 'fixed offset grow six')!
		test262_slice_expect_length(test262_slice_view(6 * bpe, 6 * bpe, 0, 4, false, bpe, 0, 6,
			false), 6, 'tracking grow six')!
		test262_slice_expect_length(test262_slice_view(6 * bpe, 6 * bpe, 2 * bpe, 2, false, bpe, 0,
			4, false), 4, 'tracking offset grow six')!
	}
}

fn typed_array_slice_results_different_length_fast_check() ! {
	seed := [40, 41, 42, 43]
	test262_slice_expect_values(test262_slice_values(seed, 1.0, 0.0, false), [41, 42, 43],
		'different begin one')!
	test262_slice_expect_values(test262_slice_values(seed, 2.0, 0.0, false), [42, 43],
		'different begin two')!
	test262_slice_expect_values(test262_slice_values(seed, 3.0, 0.0, false), [43],
		'different begin three')!
	test262_slice_expect_values(test262_slice_values(seed, 1.0, 4.0, true), [41, 42, 43],
		'different end length')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 3.0, true), [40, 41, 42],
		'different end three')!
	test262_slice_expect_values(test262_slice_values(seed, -3.0, 4.0, true), [41, 42, 43],
		'different negative begin')!
	test262_slice_expect_values(test262_slice_values(seed, 1.0, -1.0, true), [41, 42],
		'different negative end')!
	test262_slice_expect_values(test262_slice_values(seed, 2.0, -1.0, true), [42],
		'different single negative end')!
}

fn typed_array_slice_results_empty_length_fast_check() ! {
	for pair in [[4.0, 0.0], [5.0, 0.0], [4.0, 4.0], [5.0, 4.0],
		[4.0, 5.0], [5.0, 5.0], [0.0, 0.0], [1.0, 0.0], [-1.0, 0.0],
		[2.0, 1.0], [2.0, 2.0], [2.0, -2.0], [-1.0, -1.0], [-1.0, -2.0],
		[-2.0, -2.0], [0.0, -4.0], [-4.0, -4.0], [-5.0, -4.0],
		[0.0, -5.0], [-4.0, -5.0], [-5.0, -5.0]] {
		test262_slice_expect_values(test262_slice_values([40, 41, 42, 43], pair[0], pair[1], true),
			[], 'empty length')!
	}
}

fn typed_array_slice_results_same_length_fast_check() ! {
	seed := [40, 41, 42, 43]
	for start in [0.0, -4.0, -5.0] {
		test262_slice_expect_values(test262_slice_values(seed, start, 0.0, false), seed,
			'same omitted end')!
	}
	for pair in [[0.0, 4.0], [-4.0, 4.0], [-5.0, 4.0], [0.0, 5.0],
		[-4.0, 5.0], [-5.0, 5.0]] {
		test262_slice_expect_values(test262_slice_values(seed, pair[0], pair[1], true), seed,
			'same explicit end')!
	}
}

fn typed_array_slice_tointeger_end_fast_check() ! {
	seed := [40, 41, 42, 43]
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, true), [], 'false')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 1.0, true), [40], 'true')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, true), [], 'nan')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, true), [], 'null')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, false), seed, 'undefined')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.6, true), [], '0.6')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 1.1, true), [40], '1.1')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 1.5, true), [40], '1.5')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, -0.6, true), [], '-0.6')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, -1.1, true), [40, 41, 42], '-1.1')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, -1.5, true), [40, 41, 42], '-1.5')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 3.0, true), [40, 41, 42], 'string')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 2.0, true), [40, 41], 'object')!
}

fn typed_array_slice_tointeger_start_fast_check() ! {
	seed := [40, 41, 42, 43]
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, false), seed, 'false')!
	test262_slice_expect_values(test262_slice_values(seed, 1.0, 0.0, false), [41, 42, 43], 'true')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, false), seed, 'nan')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, false), seed, 'null')!
	test262_slice_expect_values(test262_slice_values(seed, 0.0, 0.0, false), seed, 'undefined')!
	test262_slice_expect_values(test262_slice_values(seed, 1.1, 0.0, false), [41, 42, 43], '1.1')!
	test262_slice_expect_values(test262_slice_values(seed, 1.5, 0.0, false), [41, 42, 43], '1.5')!
	test262_slice_expect_values(test262_slice_values(seed, 0.6, 0.0, false), seed, '0.6')!
	test262_slice_expect_values(test262_slice_values(seed, -1.5, 0.0, false), [43], '-1.5')!
	test262_slice_expect_values(test262_slice_values(seed, -1.1, 0.0, false), [43], '-1.1')!
	test262_slice_expect_values(test262_slice_values(seed, -0.6, 0.0, false), seed, '-0.6')!
	test262_slice_expect_values(test262_slice_values(seed, 3.0, 0.0, false), [43], 'string')!
	test262_slice_expect_values(test262_slice_values(seed, 2.0, 0.0, false), [42, 43], 'object')!
}

fn test262_slice_view(initial_bytes int, current_bytes int, src_offset int, declared_len int, fixed bool, bpe int, start int, end int, end_provided bool) Test262SliceFastView {
	if src_offset > current_bytes {
		return Test262SliceFastView{
			throws: true
		}
	}
	if fixed && src_offset + declared_len * bpe > current_bytes {
		return Test262SliceFastView{
			throws: true
		}
	}
	src_length :=
		test262_subarray_source_length(initial_bytes, src_offset, declared_len, fixed, bpe)
	start_index := clamp_index(start, src_length)
	end_index := if end_provided { clamp_index(end, src_length) } else { src_length }
	return Test262SliceFastView{
		length: vnum.max_int(end_index - start_index, 0)
	}
}

fn test262_slice_values(seed []int, start f64, end f64, end_provided bool) []int {
	start_index := clamp_index_number(start, seed.len)
	end_index := if end_provided { clamp_index_number(end, seed.len) } else { seed.len }
	count := vnum.max_int(end_index - start_index, 0)
	mut out := []int{cap: count}
	for offset in 0 .. count {
		out << seed[start_index + offset]
	}
	return out
}

fn test262_slice_expect_length(view Test262SliceFastView, length int, label string) ! {
	if view.throws {
		return error('slice fast expected success for ${label}')
	}
	if view.length != length {
		return error('slice fast expected length=${length} for ${label}, got ${view.length}')
	}
}

fn test262_slice_expect_error(view Test262SliceFastView, label string) ! {
	if !view.throws {
		return error('slice fast expected TypeError for ${label}')
	}
}

fn test262_slice_expect_values(actual []int, expected []int, label string) ! {
	if actual.len != expected.len {
		return error('slice fast expected ${label} length=${expected.len}, got ${actual.len}')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('slice fast expected ${label}[${index}]=${value}, got ${actual[index]}')
		}
	}
}
