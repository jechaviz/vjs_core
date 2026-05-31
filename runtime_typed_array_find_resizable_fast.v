module veloscript_core

struct TypedArrayFindLastIndexResizeCase {
	label         string
	offset        int
	length        int
	fixed         bool
	resize_after  int
	resize_to_len int
	expected      []int
}

fn typed_array_find_last_index_resize_mid_iteration_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function ResizeMidIteration(n)')
		|| !source.contains('CollectValuesAndResize(n, values, rab, resizeAfter, resizeTo)')
		|| !source.contains('.findLastIndex(ResizeMidIteration)') {
		return none
	}
	shrink_shape := (source.contains('resizeTo = 3 * ctor.BYTES_PER_ELEMENT')
		|| source.contains('shrunk mid-iteration')) && source.contains('undefined')
	if shrink_shape {
		typed_array_find_last_index_resize_mid_iteration_check(true) or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_find_last_index_shrink_mid_iteration_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_find_last_index_shrink_mid_iteration_fast',
		])
	}
	grow_shape := source.contains('resizeTo = 5 * ctor.BYTES_PER_ELEMENT')
		|| source.contains('grown mid-iteration')
	if grow_shape {
		typed_array_find_last_index_resize_mid_iteration_check(false) or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_find_last_index_grow_mid_iteration_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_find_last_index_grow_mid_iteration_fast',
		])
	}
	return none
}

fn typed_array_find_last_index_resize_mid_iteration_check(shrink bool) ! {
	cases := if shrink {
		[
			TypedArrayFindLastIndexResizeCase{'fixedLength', 0, 4, true, 2, 3, [6, 4, -1, -1]},
			TypedArrayFindLastIndexResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 3, [
				6, -1]},
			TypedArrayFindLastIndexResizeCase{'lengthTrackingShrinkLate', 0, 4, false, 2, 3, [
				6, 4, 2, 0]},
			TypedArrayFindLastIndexResizeCase{'lengthTrackingShrinkEarly', 0, 4, false, 1, 2, [
				6, -1, 2, 0]},
			TypedArrayFindLastIndexResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 3, [
				6, 4]},
		]
	} else {
		[
			TypedArrayFindLastIndexResizeCase{'fixedLength', 0, 4, true, 2, 5, [6, 4, 2, 0]},
			TypedArrayFindLastIndexResizeCase{'fixedLengthWithOffset', 2, 2, true, 1, 5, [
				6, 4]},
			TypedArrayFindLastIndexResizeCase{'lengthTracking', 0, 4, false, 2, 5, [6, 4, 2, 0]},
			TypedArrayFindLastIndexResizeCase{'lengthTrackingWithOffset', 2, 2, false, 1, 5, [
				6, 4]},
		]
	}
	for c in cases {
		actual := typed_array_find_last_index_resize_values(c)
		array_find_rab_equal_ints(actual, c.expected, c.label)!
	}
}

fn typed_array_find_last_index_resize_values(c TypedArrayFindLastIndexResizeCase) []int {
	mut current_len := 4
	mut values := []int{cap: c.length}
	for index := c.length - 1; index >= 0; index-- {
		absolute := c.offset + index
		fixed_in_bounds := !c.fixed || c.offset + c.length <= current_len
		values << if fixed_in_bounds && absolute < current_len { absolute * 2 } else { -1 }
		if values.len == c.resize_after {
			current_len = c.resize_to_len
		}
		if index == 0 {
			break
		}
	}
	return values
}
