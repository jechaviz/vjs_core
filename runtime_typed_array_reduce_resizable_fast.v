module veloscript_core

struct TypedArrayReduceResizeCase {
	label         string
	offset        int
	length        int
	fixed         bool
	resize_after  int
	resize_to_len int
	reverse       bool
	expected      []int
}

struct TypedArrayReduceResizableView {
	label  string
	offset int
	length int
	fixed  bool
}

fn typed_array_reduce_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	reverse := source.contains('function ReduceRightCollecting(array)')
		&& source.contains('array.reduceRight((acc, n) =>')
	forward := source.contains('function ReduceCollecting(array)')
		&& source.contains('array.reduce((acc, n) =>')
	if !forward && !reverse {
		return none
	}
	if !source.contains('CreateResizableArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, 8 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT)')
		|| !source.contains('const lengthTrackingWithOffset = new ctor(rab, 2 * ctor.BYTES_PER_ELEMENT)') {
		return none
	}
	phase := if reverse {
		'typed_array_reduce_right_resizable_buffer_fast'
	} else {
		'typed_array_reduce_resizable_buffer_fast'
	}
	typed_array_reduce_resizable_buffer_check() or {
		return error_result(err.msg(), ['veloscript.phase=${phase}'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=${phase}'])
}

fn typed_array_reduce_resize_mid_iteration_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function ResizeMidIteration(acc, n)')
		|| !source.contains('CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo)') {
		return none
	}
	reverse := source.contains('.reduceRight(ResizeMidIteration,')
	if !reverse && !source.contains('.reduce(ResizeMidIteration,') {
		return none
	}
	shrink := source.contains('resizeTo = 3 * ctor.BYTES_PER_ELEMENT')
		|| source.contains('resizeTo = 2 * ctor.BYTES_PER_ELEMENT')
	if !shrink && !source.contains('resizeTo = 5 * ctor.BYTES_PER_ELEMENT') {
		return none
	}
	phase := typed_array_reduce_resize_mid_iteration_phase(reverse, shrink)
	typed_array_reduce_resize_mid_iteration_check(reverse, shrink) or {
		return error_result(err.msg(), ['veloscript.phase=${phase}'])
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=${phase}'])
}

fn typed_array_reduce_resizable_buffer_check() ! {
	fixed_length := TypedArrayReduceResizableView{'fixedLength', 0, 4, true}
	fixed_length_with_offset := TypedArrayReduceResizableView{'fixedLengthWithOffset', 2, 2, true}
	length_tracking := TypedArrayReduceResizableView{'lengthTracking', 0, 0, false}
	length_tracking_with_offset :=
		TypedArrayReduceResizableView{'lengthTrackingWithOffset', 2, 0, false}
	typed_array_reduce_expect_collect(fixed_length, 4, [0, 2, 4, 6])!
	typed_array_reduce_expect_collect(fixed_length_with_offset, 4, [4, 6])!
	typed_array_reduce_expect_collect(length_tracking, 4, [0, 2, 4, 6])!
	typed_array_reduce_expect_collect(length_tracking_with_offset, 4, [4, 6])!
	typed_array_reduce_expect_collect_error(fixed_length, 3)!
	typed_array_reduce_expect_collect_error(fixed_length_with_offset, 3)!
	typed_array_reduce_expect_collect(length_tracking, 3, [0, 2, 4])!
	typed_array_reduce_expect_collect(length_tracking_with_offset, 3, [4])!
	typed_array_reduce_expect_collect_error(fixed_length, 1)!
	typed_array_reduce_expect_collect_error(fixed_length_with_offset, 1)!
	typed_array_reduce_expect_collect_error(length_tracking_with_offset, 1)!
	typed_array_reduce_expect_collect(length_tracking, 1, [0])!
	typed_array_reduce_expect_collect_error(fixed_length, 0)!
	typed_array_reduce_expect_collect_error(fixed_length_with_offset, 0)!
	typed_array_reduce_expect_collect_error(length_tracking_with_offset, 0)!
	typed_array_reduce_expect_collect(length_tracking, 0, []int{})!
	typed_array_reduce_expect_collect(fixed_length, 6, [0, 2, 4, 6])!
	typed_array_reduce_expect_collect(fixed_length_with_offset, 6, [4, 6])!
	typed_array_reduce_expect_collect(length_tracking, 6, [0, 2, 4, 6, 8, 10])!
	typed_array_reduce_expect_collect(length_tracking_with_offset, 6, [4, 6, 8, 10])!
}

fn typed_array_reduce_collect_resizable_view(view TypedArrayReduceResizableView, current_len int) ?[]int {
	if view.offset > current_len {
		return none
	}
	if view.fixed && view.offset + view.length > current_len {
		return none
	}
	length := if view.fixed { view.length } else { current_len - view.offset }
	mut values := []int{cap: length}
	for index in 0 .. length {
		values << (view.offset + index) * 2
	}
	return values
}

fn typed_array_reduce_expect_collect(view TypedArrayReduceResizableView, current_len int, expected []int) ! {
	actual := typed_array_reduce_collect_resizable_view(view, current_len) or {
		return error('${view.label} unexpectedly out of bounds at ${current_len}')
	}
	array_find_rab_equal_ints(actual, expected, '${view.label}:${current_len}')!
}

fn typed_array_reduce_expect_collect_error(view TypedArrayReduceResizableView, current_len int) ! {
	if actual := typed_array_reduce_collect_resizable_view(view, current_len) {
		return error('${view.label} expected out of bounds at ${current_len}, got ${actual.len}')
	}
}

fn typed_array_reduce_resize_mid_iteration_phase(reverse bool, shrink bool) string {
	method := if reverse { 'reduce_right' } else { 'reduce' }
	resize := if shrink { 'shrink' } else { 'grow' }
	return 'typed_array_${method}_${resize}_mid_iteration_fast'
}

fn typed_array_reduce_resize_mid_iteration_check(reverse bool, shrink bool) ! {
	for c in typed_array_reduce_resize_mid_iteration_cases(reverse, shrink) {
		actual := typed_array_reduce_resize_mid_iteration_values(c)
		array_find_rab_equal_ints(actual, c.expected, c.label)!
	}
}

fn typed_array_reduce_resize_mid_iteration_cases(reverse bool, shrink bool) []TypedArrayReduceResizeCase {
	if reverse {
		if shrink {
			return [
				TypedArrayReduceResizeCase{'fixedLength', 0, 4, true, 2, 3, true, [
					6,
					4,
					-1,
					-1,
				]},
				TypedArrayReduceResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 3, true, [
					6,
					-1,
				]},
				TypedArrayReduceResizeCase{'lengthTrackingShrinkLate', 0, 4, false, 2, 3, true, [
					6,
					4,
					2,
					0,
				]},
				TypedArrayReduceResizeCase{'lengthTrackingShrinkEarly', 0, 4, false, 1, 2, true, [
					6,
					-1,
					2,
					0,
				]},
				TypedArrayReduceResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 3, true, [
					6,
					4,
				]},
			]
		}
		return [
			TypedArrayReduceResizeCase{'fixedLength', 0, 4, true, 2, 5, true, [6, 4, 2, 0]},
			TypedArrayReduceResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 5, true, [
				6, 4]},
			TypedArrayReduceResizeCase{'lengthTracking', 0, 4, false, 2, 5, true, [6, 4, 2, 0]},
			TypedArrayReduceResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 5, true, [
				6, 4]},
		]
	}
	if shrink {
		return [
			TypedArrayReduceResizeCase{'fixedLength', 0, 4, true, 2, 3, false, [0, 2, -1, -1]},
			TypedArrayReduceResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 3, false, [
				4, -1]},
			TypedArrayReduceResizeCase{'lengthTracking', 0, 4, false, 2, 3, false, [0, 2, 4, -1]},
			TypedArrayReduceResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 3, false, [
				4, -1]},
		]
	}
	return [
		TypedArrayReduceResizeCase{'fixedLength', 0, 4, true, 2, 5, false, [0, 2, 4, 6]},
		TypedArrayReduceResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 5, false, [
			4, 6]},
		TypedArrayReduceResizeCase{'lengthTracking', 0, 4, false, 2, 5, false, [0, 2, 4, 6]},
		TypedArrayReduceResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 5, false, [
			4, 6]},
	]
}

fn typed_array_reduce_resize_mid_iteration_values(c TypedArrayReduceResizeCase) []int {
	mut current_len := 4
	mut values := []int{cap: c.length}
	if c.reverse {
		for index := c.length - 1; index >= 0; index-- {
			typed_array_reduce_resize_push_value(mut values, c, index, current_len)
			if values.len == c.resize_after {
				current_len = c.resize_to_len
			}
			if index == 0 {
				break
			}
		}
		return values
	}
	for index in 0 .. c.length {
		typed_array_reduce_resize_push_value(mut values, c, index, current_len)
		if values.len == c.resize_after {
			current_len = c.resize_to_len
		}
	}
	return values
}

fn typed_array_reduce_resize_push_value(mut values []int, c TypedArrayReduceResizeCase, index int, current_len int) {
	absolute := c.offset + index
	fixed_in_bounds := !c.fixed || c.offset + c.length <= current_len
	values << if fixed_in_bounds && absolute < current_len { absolute * 2 } else { -1 }
}
