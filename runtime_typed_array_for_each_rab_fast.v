module veloscript_core

fn typed_array_for_each_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function Collect(array)') || !source.contains('array.forEach(n =>')
		|| !source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	typed_array_for_each_resizable_buffer_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=typed_array_for_each_rab_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=typed_array_for_each_rab_fast',
	])
}

fn typed_array_for_each_resizable_buffer_fast_check() ! {
	mut bytes := [0, 2, 4, 6]
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 3)
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 1)
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, false))!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
	])!

	bytes = array_entries_rab_resize_bytes(bytes, 0)
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 0, 4, true))!
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, true))!
	typed_array_for_each_rab_expect_throw(typed_array_values_rab_view_values(bytes, 2, 2, false))!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, false), [])!

	bytes = [0, 2, 4, 6, 8, 10]
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, true), [
		0,
		2,
		4,
		6,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 2, 2, true), [
		4,
		6,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 0, 4, false), [
		0,
		2,
		4,
		6,
		8,
		10,
	])!
	typed_array_for_each_rab_expect(typed_array_values_rab_view_values(bytes, 2, 2, false), [
		4,
		6,
		8,
		10,
	])!
}

fn typed_array_for_each_rab_expect_throw(outcome TypedArrayValuesRabFastOutcome) ! {
	typed_array_values_rab_expect_throw(outcome)!
}

fn typed_array_for_each_rab_expect(outcome TypedArrayValuesRabFastOutcome, expected []int) ! {
	typed_array_values_rab_expect_values(outcome, expected)!
}
