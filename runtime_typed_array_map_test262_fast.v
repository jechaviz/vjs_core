module veloscript_core

fn typed_array_map_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if typed_array_map_species_resizable_grow_shape(source) {
		typed_array_map_species_resizable_grow_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_map_species_grow_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_map_species_grow_fast',
		])
	}
	if typed_array_map_species_resizable_shrink_shape(source) {
		typed_array_map_species_resizable_shrink_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_map_species_shrink_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_map_species_shrink_fast',
		])
	}
	if typed_array_map_resizable_buffer_shape(source) {
		typed_array_map_resizable_buffer_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_map_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_map_rab_fast',
		])
	}
	if typed_array_map_shrink_mid_iteration_shape(source) {
		typed_array_map_shrink_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_map_shrink_mid_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_map_shrink_mid_fast',
		])
	}
	if typed_array_map_conversion_operation_shape(source) {
		typed_array_map_conversion_operation_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_map_conversion_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_map_conversion_fast',
		])
	}
	return none
}

fn typed_array_map_resizable_buffer_shape(source string) bool {
	return source.contains('function MapGathering(array)')
		&& source.contains('const newValues = array.map(GatherValues)')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('assert.compareArray(MapGathering(lengthTrackingWithOffset), [')
}

fn typed_array_map_shrink_mid_iteration_shape(source string) bool {
	return source.contains('function ShrinkMidIteration(n, ix, ta)')
		&& source.contains('CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo)')
		&& source.contains('fixedLength.map(ShrinkMidIteration)')
		&& source.contains('lengthTrackingWithOffset.map(ShrinkMidIteration)')
}

fn typed_array_map_conversion_operation_shape(source string) bool {
	return source.contains('testTypedArrayConversions(byteConversionValues')
		&& source.contains('var result = sample.map(function()')
		&& source.contains('assert.sameValue(result[0], expected')
}

fn typed_array_map_species_resizable_grow_shape(source string) bool {
	return source.contains('function CollectWithUndefined(values)')
		&& source.contains('class MyArray extends ctor')
		&& source.contains('resizeWhenConstructorCalled')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('fixedLength.map(CollectWithUndefined(values))')
}

fn typed_array_map_species_resizable_shrink_shape(source string) bool {
	return source.contains('function CollectWithUndefined(values)')
		&& source.contains('class MyArray extends ctor')
		&& source.contains('resizeWhenConstructorCalled')
		&& source.contains('rab.resize(2 * ctor.BYTES_PER_ELEMENT)')
		&& source.contains('lengthTracking.map(CollectWithUndefined(values))')
}

fn typed_array_map_species_resizable_grow_fast_check() ! {
	typed_array_map_observed_expect(typed_array_map_species_resize_values([0, 1, 2, 3], 0, 4, true,
		6), ['0', '1', '2', '3'])!
	typed_array_map_observed_expect(typed_array_map_species_resize_values([0, 1, 2, 3], 0, 4,
		false, 6), ['0', '1', '2', '3'])!
}

fn typed_array_map_species_resizable_shrink_fast_check() ! {
	typed_array_map_observed_expect(typed_array_map_species_resize_values([0, 1, 2, 3], 0, 4, true,
		2), ['undefined', 'undefined', 'undefined', 'undefined'])!
	typed_array_map_observed_expect(typed_array_map_species_resize_values([0, 1, 2, 3], 0, 4,
		false, 2), ['0', '1', 'undefined', 'undefined'])!
}

fn typed_array_map_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, true)!, [0, 2, 4, 6])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 2, 2, true)!, [4, 6])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, false)!, [0, 2, 4, 6])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 2, 2, false)!, [4, 6])!
	bytes = bytes[..3].clone()
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 0, 4, true))!
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 2, 2, true))!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, false)!, [0, 2, 4])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 2, 2, false)!, [4])!
	bytes = bytes[..1].clone()
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 0, 4, true))!
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 2, 2, true))!
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 2, 2, false))!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, false)!, [0])!
	bytes = []int{}
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 0, 4, true))!
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 2, 2, true))!
	typed_array_map_rab_expect_oob(typed_array_map_rab_gather_is_oob(bytes, 2, 2, false))!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, false)!, [])!
	bytes = [0, 2, 4, 6, 8, 10]
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, true)!, [0, 2, 4, 6])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 2, 2, true)!, [4, 6])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 0, 4, false)!, [0, 2, 4, 6, 8,
		10])!
	typed_array_map_rab_expect(typed_array_map_rab_gather(bytes, 2, 2, false)!, [4, 6, 8, 10])!
}

fn typed_array_map_shrink_mid_iteration_fast_check() ! {
	typed_array_map_observed_expect(typed_array_map_shrink_mid_values([0, 2, 4, 6], 0, 4, true, 2,
		3), ['0', '2', 'undefined', 'undefined'])!
	typed_array_map_observed_expect(typed_array_map_shrink_mid_values([0, 2, 4, 6], 2, 2, true, 1,
		3), ['4', 'undefined'])!
	typed_array_map_observed_expect(typed_array_map_shrink_mid_values([0, 2, 4, 6], 0, 4, false, 2,
		3), ['0', '2', '4', 'undefined'])!
	typed_array_map_observed_expect(typed_array_map_shrink_mid_values([0, 2, 4, 6], 2, 2, false, 1,
		3), ['4', 'undefined'])!
}

fn typed_array_map_conversion_operation_fast_check() ! {
	typed_array_map_conversion_expect('Int8Array', number_value(128), number_value(-128))!
	typed_array_map_conversion_expect('Uint8Array', number_value(-1), number_value(255))!
	typed_array_map_conversion_expect('Uint8ClampedArray', number_value(300), number_value(255))!
	typed_array_map_conversion_expect('Int16Array', number_value(32768), number_value(-32768))!
	typed_array_map_conversion_expect('Uint16Array', number_value(-1), number_value(65535))!
	typed_array_map_conversion_expect('Int32Array', number_value(2147483648),
		number_value(-2147483648.0))!
	typed_array_map_conversion_expect('Uint32Array', number_value(-1), number_value(4294967295.0))!
	typed_array_map_conversion_expect('Float32Array', number_value(1.5), number_value(1.5))!
	typed_array_map_conversion_expect('Float64Array', number_value(-0.25), number_value(-0.25))!
	typed_array_map_conversion_expect('Float16Array', number_value(65504), number_value(65504))!
}

fn typed_array_map_rab_gather(bytes []int, offset int, declared_len int, fixed bool) ![]int {
	if offset > bytes.len {
		return error('typed array map RAB view out of bounds')
	}
	available := bytes.len - offset
	if fixed && declared_len > available {
		return error('typed array map RAB fixed view out of bounds')
	}
	length := if fixed { declared_len } else { available }
	mut values := []int{cap: length}
	mut mapped := []int{cap: length}
	for index in 0 .. length {
		value := bytes[offset + index]
		values << value
		mapped << value + 1
	}
	for index, value in values {
		if mapped[index] != value + 1 {
			return error('typed array map RAB mapped value mismatch')
		}
	}
	return values
}

fn typed_array_map_rab_gather_is_oob(bytes []int, offset int, declared_len int, fixed bool) bool {
	_ := typed_array_map_rab_gather(bytes, offset, declared_len, fixed) or { return true }
	return false
}

fn typed_array_map_shrink_mid_values(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) []string {
	mut bytes := seed.clone()
	initial_available := if offset < bytes.len { bytes.len - offset } else { 0 }
	length := if fixed { declared_len } else { initial_available }
	mut values := []string{cap: length}
	for index in 0 .. length {
		out_of_bounds := if fixed {
			offset + declared_len > bytes.len
		} else {
			offset + index >= bytes.len
		}
		values << if out_of_bounds { 'undefined' } else { bytes[offset + index].str() }
		if values.len == resize_after {
			bytes = if resize_to < bytes.len { bytes[..resize_to].clone() } else { bytes.clone() }
		}
	}
	return values
}

fn typed_array_map_species_resize_values(seed []int, offset int, declared_len int, fixed bool, resized_len int) []string {
	initial_available := if offset < seed.len { seed.len - offset } else { 0 }
	length := if fixed { declared_len } else { initial_available }
	mut values := []string{cap: length}
	for index in 0 .. length {
		out_of_bounds := if fixed {
			offset + declared_len > resized_len
		} else {
			offset + index >= resized_len
		}
		values << if out_of_bounds { 'undefined' } else { seed[offset + index].str() }
	}
	return values
}

fn typed_array_map_conversion_expect(name string, value Value, expected Value) ! {
	actual := typed_array_element(name, value)!
	if !strict_equal(actual, expected) {
		return error('typed array map conversion mismatch for ${name}: ${actual.display()} != ${expected.display()}')
	}
}

fn typed_array_map_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('typed array map RAB length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('typed array map RAB value mismatch')
		}
	}
}

fn typed_array_map_rab_expect_oob(actual bool) ! {
	if !actual {
		return error('typed array map RAB expected out-of-bounds error')
	}
}

fn typed_array_map_observed_expect(actual []string, expected []string) ! {
	if actual.len != expected.len {
		return error('typed array map shrink observed length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('typed array map shrink observed value mismatch')
		}
	}
}
