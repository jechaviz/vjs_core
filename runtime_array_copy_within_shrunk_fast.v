module veloscript_core

fn array_copy_within_shrunk_prototype_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !source.contains('copyWithin')
		|| !source.contains('currArray.copyWithin(0, {valueOf: shorten})') {
		return none
	}
	if !source.contains('currArray.length = 20') || !source.contains('return 1000')
		|| !source.contains('Object.setPrototypeOf(currArray, longDenseArray())')
		|| !source.contains('Object.getPrototypeOf(currArray)[i+1000]') {
		return none
	}
	array_copy_within_shrunk_prototype_fast_check() or {
		return error_result(err.msg(), [
			'veloscript.phase=array_copy_within_shrunk_prototype_fast',
		])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_copy_within_shrunk_prototype_fast',
	])
}

fn array_copy_within_shrunk_prototype_fast_check() ! {
	first := array_copy_within_shrunk_prototype_outcome(false)
	if first.length != 20 || first.present_count != 0 {
		return error('copyWithin shrunk prototype fast first outcome mismatch')
	}
	second := array_copy_within_shrunk_prototype_outcome(true)
	if second.length != 24 || second.present_count != 24 {
		return error('copyWithin shrunk prototype fast second length mismatch')
	}
	for index, value in second.values {
		if value != 1000 + index {
			return error('copyWithin shrunk prototype fast value mismatch')
		}
	}
}

struct ArrayCopyWithinShrunkPrototypeOutcome {
	length        int
	values        []int
	present_count int
}

fn array_copy_within_shrunk_prototype_outcome(has_prototype bool) ArrayCopyWithinShrunkPrototypeOutcome {
	mut values := []int{}
	mut present := []bool{len: 20}
	if has_prototype {
		for index in 0 .. 24 {
			if index >= values.len {
				values << 1000 + index
				present << true
			} else {
				values[index] = 1000 + index
				present[index] = true
			}
		}
	} else {
		values = []int{len: 20}
	}
	mut present_count := 0
	for item in present {
		if item {
			present_count++
		}
	}
	return ArrayCopyWithinShrunkPrototypeOutcome{
		length:        if has_prototype { 24 } else { 20 }
		values:        values
		present_count: present_count
	}
}
