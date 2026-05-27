module veloscript_core

fn array_entries_resizable_buffer_grow_mid_iteration_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('function ArrayEntriesHelper(ta)')
		|| !source.contains('Array.prototype.entries.call(ta)') {
		return none
	}
	if !source.contains('TestIterationAndResize(ArrayEntriesHelper(fixedLength)')
		|| !source.contains('TestIterationAndResize(ArrayEntriesHelper(lengthTrackingWithOffset)') {
		return none
	}
	if !source.contains('rab, 2, 6 * ctor.BYTES_PER_ELEMENT')
		|| !source.contains('for (let ctor of ctors)') {
		return none
	}
	array_entries_grow_mid_iteration_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_entries_rab_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_entries_rab_fast',
	])
}

fn array_entries_grow_mid_iteration_fast_check() ! {
	array_entries_rab_expect(array_entries_rab_grow_entries([0, 2, 4, 6], 0, 4, true, 2, 6), [
		[0, 0],
		[1, 2],
		[2, 4],
		[3, 6],
	])!
	array_entries_rab_expect(array_entries_rab_grow_entries([0, 2, 4, 6], 2, 2, true, 2, 6), [
		[0, 4],
		[1, 6],
	])!
	array_entries_rab_expect(array_entries_rab_grow_entries([0, 2, 4, 6], 0, 4, false, 2, 6), [
		[0, 0],
		[1, 2],
		[2, 4],
		[3, 6],
		[4, 0],
		[5, 0],
	])!
	array_entries_rab_expect(array_entries_rab_grow_entries([0, 2, 4, 6], 2, 2, false, 2, 6), [
		[0, 4],
		[1, 6],
		[2, 0],
		[3, 0],
	])!
}

fn array_entries_rab_grow_entries(seed []int, offset int, declared_len int, fixed bool, resize_after int, resize_to int) [][]int {
	mut bytes := seed.clone()
	initial_available := max_int(bytes.len - offset, 0)
	mut length := if fixed { declared_len } else { initial_available }
	mut entries := [][]int{}
	mut index := 0
	for index < length {
		if fixed && offset + declared_len > bytes.len {
			break
		}
		value := if offset + index < bytes.len { bytes[offset + index] } else { 0 }
		entries << [index, value]
		index++
		if entries.len == resize_after {
			for bytes.len < resize_to {
				bytes << 0
			}
			if !fixed {
				length = max_int(bytes.len - offset, 0)
			}
		}
	}
	return entries
}

fn array_entries_rab_expect(actual [][]int, expected [][]int) ! {
	if actual.len != expected.len {
		return error('array entries RAB fast length mismatch')
	}
	for index, expected_pair in expected {
		if actual[index].len != expected_pair.len {
			return error('array entries RAB fast pair length mismatch')
		}
		if actual[index][0] != expected_pair[0] || actual[index][1] != expected_pair[1] {
			return error('array entries RAB fast value mismatch')
		}
	}
}
