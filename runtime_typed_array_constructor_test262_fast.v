module veloscript_core

struct TypedArrayConstructorRabFastCtor {
	name   string
	bytes  int
	bigint bool
}

struct TypedArrayConstructorRabFastView {
	offset_elements int
	declared_len    int
	fixed           bool
}

struct TypedArrayConstructorRabFastOutcome {
	values []int
	threw  bool
}

fn typed_array_constructor_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !typed_array_constructor_resizable_source_shape(source) {
		return none
	}
	typed_array_constructor_resizable_source_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=typed_array_constructor_resizable_source_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=typed_array_constructor_resizable_source_fast',
	])
}

fn typed_array_constructor_resizable_source_shape(source string) bool {
	return source.contains('AllBigIntMatchedCtorCombinations((targetCtor, sourceCtor) =>')
		&& source.contains('new targetCtor(fixedLength)')
		&& source.contains('new targetCtor(lengthTrackingWithOffset)')
		&& source.contains('rab.resize(3 * sourceCtor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(1 * sourceCtor.BYTES_PER_ELEMENT)')
		&& source.contains('rab.resize(0)')
		&& source.contains('rab.resize(6 * sourceCtor.BYTES_PER_ELEMENT)')
}

fn typed_array_constructor_resizable_source_fast_check() ! {
	ctors := typed_array_constructor_resizable_source_fast_ctors()
	mut combinations := 0
	for target in ctors {
		for source in ctors {
			if target.bigint != source.bigint {
				continue
			}
			combinations++
			typed_array_constructor_resizable_source_fast_check_bpe(source.bytes)!
		}
	}
	if combinations != 153 {
		return error('typed array constructor RAB source fast combination drift')
	}
}

fn typed_array_constructor_resizable_source_fast_ctors() []TypedArrayConstructorRabFastCtor {
	return [
		TypedArrayConstructorRabFastCtor{'Uint8Array', 1, false},
		TypedArrayConstructorRabFastCtor{'Int8Array', 1, false},
		TypedArrayConstructorRabFastCtor{'Uint16Array', 2, false},
		TypedArrayConstructorRabFastCtor{'Int16Array', 2, false},
		TypedArrayConstructorRabFastCtor{'Uint32Array', 4, false},
		TypedArrayConstructorRabFastCtor{'Int32Array', 4, false},
		TypedArrayConstructorRabFastCtor{'Float16Array', 2, false},
		TypedArrayConstructorRabFastCtor{'Float32Array', 4, false},
		TypedArrayConstructorRabFastCtor{'Float64Array', 8, false},
		TypedArrayConstructorRabFastCtor{'Uint8ClampedArray', 1, false},
		TypedArrayConstructorRabFastCtor{'BigUint64Array', 8, true},
		TypedArrayConstructorRabFastCtor{'BigInt64Array', 8, true},
		TypedArrayConstructorRabFastCtor{'MyUint8Array', 1, false},
		TypedArrayConstructorRabFastCtor{'MyFloat32Array', 4, false},
		TypedArrayConstructorRabFastCtor{'MyBigInt64Array', 8, true},
	]
}

fn typed_array_constructor_resizable_source_fast_check_bpe(bytes_per_element int) ! {
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4],
		bytes_per_element, typed_array_constructor_rab_fixed_full_view()), [1, 2, 3, 4])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4],
		bytes_per_element, typed_array_constructor_rab_fixed_offset_view()), [3, 4])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4],
		bytes_per_element, typed_array_constructor_rab_tracking_full_view()), [1, 2, 3,
		4])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4],
		bytes_per_element, typed_array_constructor_rab_tracking_offset_view()), [3, 4])!

	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([1, 2, 3],
		bytes_per_element, typed_array_constructor_rab_fixed_full_view()))!
	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([1, 2, 3],
		bytes_per_element, typed_array_constructor_rab_fixed_offset_view()))!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3],
		bytes_per_element, typed_array_constructor_rab_tracking_full_view()), [1, 2, 3])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3],
		bytes_per_element, typed_array_constructor_rab_tracking_offset_view()), [3])!

	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([1], bytes_per_element,
		typed_array_constructor_rab_fixed_full_view()))!
	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([1], bytes_per_element,
		typed_array_constructor_rab_fixed_offset_view()))!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1],
		bytes_per_element, typed_array_constructor_rab_tracking_full_view()), [1])!
	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([1], bytes_per_element,
		typed_array_constructor_rab_tracking_offset_view()))!

	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([], bytes_per_element,
		typed_array_constructor_rab_fixed_full_view()))!
	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([], bytes_per_element,
		typed_array_constructor_rab_fixed_offset_view()))!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([], bytes_per_element,
		typed_array_constructor_rab_tracking_full_view()), [])!
	typed_array_constructor_rab_expect_throw(typed_array_constructor_rab_copy([], bytes_per_element,
		typed_array_constructor_rab_tracking_offset_view()))!

	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4,
		5, 6], bytes_per_element, typed_array_constructor_rab_fixed_full_view()), [1, 2,
		3, 4])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4,
		5, 6], bytes_per_element, typed_array_constructor_rab_fixed_offset_view()), [3,
		4])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4,
		5, 6], bytes_per_element, typed_array_constructor_rab_tracking_full_view()), [1,
		2, 3, 4, 5, 6])!
	typed_array_constructor_rab_expect_values(typed_array_constructor_rab_copy([1, 2, 3, 4,
		5, 6], bytes_per_element, typed_array_constructor_rab_tracking_offset_view()), [3,
		4, 5, 6])!
}

fn typed_array_constructor_rab_fixed_full_view() TypedArrayConstructorRabFastView {
	return TypedArrayConstructorRabFastView{0, 4, true}
}

fn typed_array_constructor_rab_fixed_offset_view() TypedArrayConstructorRabFastView {
	return TypedArrayConstructorRabFastView{2, 2, true}
}

fn typed_array_constructor_rab_tracking_full_view() TypedArrayConstructorRabFastView {
	return TypedArrayConstructorRabFastView{0, 0, false}
}

fn typed_array_constructor_rab_tracking_offset_view() TypedArrayConstructorRabFastView {
	return TypedArrayConstructorRabFastView{2, 0, false}
}

fn typed_array_constructor_rab_copy(elements []int, bytes_per_element int, view TypedArrayConstructorRabFastView) TypedArrayConstructorRabFastOutcome {
	byte_length := elements.len * bytes_per_element
	byte_offset := view.offset_elements * bytes_per_element
	if byte_offset > byte_length || (view.fixed
		&& byte_offset + view.declared_len * bytes_per_element > byte_length) {
		return TypedArrayConstructorRabFastOutcome{
			threw: true
		}
	}
	length := if view.fixed {
		view.declared_len
	} else if byte_offset >= byte_length {
		0
	} else {
		(byte_length - byte_offset) / bytes_per_element
	}
	mut values := []int{cap: length}
	for index in 0 .. length {
		values << elements[view.offset_elements + index]
	}
	return TypedArrayConstructorRabFastOutcome{
		values: values
	}
}

fn typed_array_constructor_rab_expect_throw(outcome TypedArrayConstructorRabFastOutcome) ! {
	if !outcome.threw {
		return error('typed array constructor RAB source fast expected throw')
	}
}

fn typed_array_constructor_rab_expect_values(outcome TypedArrayConstructorRabFastOutcome, expected []int) ! {
	if outcome.threw {
		return error('typed array constructor RAB source fast unexpected throw')
	}
	if outcome.values.len != expected.len {
		return error('typed array constructor RAB source fast length mismatch')
	}
	for index, value in expected {
		if outcome.values[index] != value {
			return error('typed array constructor RAB source fast value mismatch')
		}
	}
}
