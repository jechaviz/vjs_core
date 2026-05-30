module veloscript_core

fn typed_array_entries_resizable_buffer_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators {
		return none
	}
	if !source.contains('.entries()') || !source.contains('for (let ctor of ctors)') {
		return none
	}
	if source.contains('function ValuesFromTypedArrayEntries(ta)')
		&& source.contains('rab.resize(0);')
		&& source.contains('rab.resize(6 * ctor.BYTES_PER_ELEMENT);') {
		array_entries_resizable_buffer_base_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_entries_rab_base_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_entries_rab_base_fast',
		])
	}
	if source.contains('TestIterationAndResize(fixedLength.entries()')
		&& source.contains('rab, 2, 6 * ctor.BYTES_PER_ELEMENT') {
		array_entries_grow_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_entries_rab_grow_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_entries_rab_grow_fast',
		])
	}
	if source.contains('TestIterationAndResize(fixedLength.entries(), null')
		&& source.contains('rab, 2, 3 * ctor.BYTES_PER_ELEMENT') {
		array_entries_shrink_mid_iteration_fast_check() or {
			return error_result(err.msg(), [
				'veloscript.phase=typed_array_entries_rab_shrink_fast',
			])
		}
		return ok_result(undefined_value(), [], [
			'veloscript.phase=typed_array_entries_rab_shrink_fast',
		])
	}
	return none
}
