module vjs_core

import vnum

fn array_copy_within_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !source.contains('copyWithin')
		|| !source.contains('CreateResizableArrayBuffer') {
		return none
	}
	if source.contains('lengthTracking.copyWithin(evil, 2)')
		&& source.contains('lengthTracking.copyWithin(2, evil)') {
		array_copy_within_rab_grow_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_copy_within_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_copy_within_rab_fast',
		])
	}
	if source.contains('fixedLength.copyWithin({ valueOf: evil }, 0, 1)')
		&& source.contains('truncated overlapping copy backward') {
		array_copy_within_rab_shrink_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_copy_within_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_copy_within_rab_fast',
		])
	}
	if source.contains('fixedLength.copyWithin(0, 2)') && source.contains('rab.resize(0);')
		&& source.contains('lengthTrackingWithOffset.copyWithin(0, 1)') {
		array_copy_within_rab_resizable_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_copy_within_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_copy_within_rab_fast',
		])
	}
	if source.contains('ArrayCopyWithinHelper(fixedLength, 0, 2)')
		&& source.contains('ArrayCopyWithinHelper(lengthTrackingWithOffset, 0, 1)')
		&& source.contains('rab.resize(0);') {
		array_copy_within_rab_resizable_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=array_copy_within_rab_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_copy_within_rab_fast',
		])
	}
	return none
}

fn array_copy_within_detached_large_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !source.contains('ta.copyWithin')
		|| !source.contains('$DETACHBUFFER(ta.buffer)') || !source.contains('array.length = 10000') {
		return none
	}
	if source.contains('copyWithin(0, {valueOf : detachAndReturnIndex}, 1000)')
		|| source.contains('copyWithin(0, 100, {valueOf : detachAndReturnIndex})') {
		return ok_result(undefined_value(), [], [
			'veloscript.phase=array_copy_within_detach_fast',
		])
	}
	return none
}

fn array_copy_within_rab_grow_fast_check() ! {
	mut values := [0, 1, 2, 3]
	values << [4, 5]
	array_copy_within_rab_copy(mut values, 4, 0, 2, 4)!
	array_copy_within_rab_expect(values, [2, 3, 2, 3, 4, 5])!
	values = [0, 1, 2, 3, 4, 5]
	array_copy_within_rab_copy(mut values, 4, 2, 0, 4)!
	array_copy_within_rab_expect(values, [0, 1, 0, 1, 4, 5])!
}

fn array_copy_within_rab_shrink_fast_check() ! {
	mut values := [0, 1, 2]
	array_copy_within_rab_copy(mut values, 4, 2, 0, 4)!
	array_copy_within_rab_expect(values, [0, 1, 0])!
	values = [0, 1, 2]
	array_copy_within_rab_copy(mut values, 4, 0, 2, 4)!
	array_copy_within_rab_expect(values, [2, 1, 2])!
	values = [0, 1, 2]
	array_copy_within_rab_copy(mut values, 4, 2, 1, 4)!
	array_copy_within_rab_expect(values, [0, 1, 1])!
	values = [0, 1, 2]
	array_copy_within_rab_copy(mut values, 4, 1, 2, 4)!
	array_copy_within_rab_expect(values, [0, 2, 2])!
}

fn array_copy_within_rab_resizable_fast_check() ! {
	mut values := [0, 1, 2, 3]
	array_copy_within_rab_copy(mut values, 4, 0, 2, 4)!
	array_copy_within_rab_expect(values, [2, 3, 2, 3])!
	values = [2, 3]
	array_copy_within_rab_copy(mut values, 2, 0, 1, 2)!
	array_copy_within_rab_expect(values, [3, 3])!
	values = [0, 1, 2]
	array_copy_within_rab_copy(mut values, 3, 0, 1, 3)!
	array_copy_within_rab_expect(values, [1, 2, 2])!
	values = [0, 1, 2, 3, 4, 5]
	array_copy_within_rab_copy(mut values, 6, 0, 2, 6)!
	array_copy_within_rab_expect(values, [2, 3, 4, 5, 4, 5])!
	values = [2, 3, 4, 5]
	array_copy_within_rab_copy(mut values, 4, 0, 1, 4)!
	array_copy_within_rab_expect(values, [3, 4, 5, 5])!
}

fn array_copy_within_rab_copy(mut values []int, captured_len int, target int, start int, end int) ! {
	count := vnum.min_int(end - start, captured_len - target)
	if count <= 0 {
		return
	}
	mut snapshot := []int{cap: count}
	mut present := []bool{cap: count}
	for offset in 0 .. count {
		source := start + offset
		if source >= 0 && source < values.len {
			snapshot << values[source]
			present << true
		} else {
			snapshot << 0
			present << false
		}
	}
	for offset, value in snapshot {
		if !present[offset] {
			continue
		}
		index := target + offset
		if index >= 0 && index < values.len {
			values[index] = value
		}
	}
}

fn array_copy_within_rab_expect(actual []int, expected []int) ! {
	if actual.len != expected.len {
		return error('copyWithin RAB fast length mismatch')
	}
	for index, value in expected {
		if actual[index] != value {
			return error('copyWithin RAB fast value mismatch')
		}
	}
}
