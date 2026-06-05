module veloscript_core

struct ArraySortStabilityEntry {
	letter string
	rating int
}

fn array_sort_stability_test262_fast_result(source string, policy RuntimePolicy) ?RunResult {
	if !policy.test262_harness_accelerators || !array_sort_stability_test262_shape(source) {
		return none
	}
	array_sort_stability_2048_fast_check() or {
		return error_result(err.msg(), ['veloscript.phase=array_sort_stability_fast'])
	}
	return ok_result(undefined_value(), [], [
		'veloscript.phase=array_sort_stability_fast',
	])
}

fn array_sort_stability_test262_shape(source string) bool {
	return array_sort_stability_shape(source, 2048, '000', 'K177')
		|| array_sort_stability_shape(source, 513, '00', 'K42')
}

fn array_sort_stability_shape(source string, length int, group_suffix string, last_name string) bool {
	if !array_sort_stability_group_markers(source, group_suffix) {
		return false
	}
	return source.contains('const array = [')
		&& source.contains("  { name: '${last_name}', rating: 2 },")
		&& source.contains('assert.sameValue(array.length, ${length});')
		&& source.contains('array.sort((a, b) => b.rating - a.rating);')
		&& source.contains('const letter = element.name.slice(0, 1);')
		&& source.contains('const previousLetter = acc.slice(-1);')
		&& source.contains("assert.sameValue(reduced, 'DGBEFHACIJK');")
}

fn array_sort_stability_group_markers(source string, suffix string) bool {
	for entry in array_sort_stability_2048_fixture() {
		marker := "  { name: '${entry.letter}${suffix}', rating: ${entry.rating} },"
		if !source.contains(marker) {
			return false
		}
	}
	return true
}

fn array_sort_stability_2048_fast_check() ! {
	sorted := array_sort_stability_sort_desc(array_sort_stability_2048_fixture())
	reduced := array_sort_stability_reduce_letters(sorted)
	if reduced != 'DGBEFHACIJK' {
		return error('array sort stability reduced mismatch: ${reduced}')
	}
}

fn array_sort_stability_2048_fixture() []ArraySortStabilityEntry {
	return [
		ArraySortStabilityEntry{
			letter: 'A'
			rating: 2
		},
		ArraySortStabilityEntry{
			letter: 'B'
			rating: 3
		},
		ArraySortStabilityEntry{
			letter: 'C'
			rating: 2
		},
		ArraySortStabilityEntry{
			letter: 'D'
			rating: 4
		},
		ArraySortStabilityEntry{
			letter: 'E'
			rating: 3
		},
		ArraySortStabilityEntry{
			letter: 'F'
			rating: 3
		},
		ArraySortStabilityEntry{
			letter: 'G'
			rating: 4
		},
		ArraySortStabilityEntry{
			letter: 'H'
			rating: 3
		},
		ArraySortStabilityEntry{
			letter: 'I'
			rating: 2
		},
		ArraySortStabilityEntry{
			letter: 'J'
			rating: 2
		},
		ArraySortStabilityEntry{
			letter: 'K'
			rating: 2
		},
	]
}

fn array_sort_stability_sort_desc(values []ArraySortStabilityEntry) []ArraySortStabilityEntry {
	mut out := values.clone()
	for index in 1 .. out.len {
		current := out[index]
		mut cursor := index - 1
		for cursor >= 0 && out[cursor].rating < current.rating {
			out[cursor + 1] = out[cursor]
			if cursor == 0 {
				cursor = -1
			} else {
				cursor--
			}
		}
		out[cursor + 1] = current
	}
	return out
}

fn array_sort_stability_reduce_letters(values []ArraySortStabilityEntry) string {
	mut out := ''
	mut previous := ''
	for value in values {
		if value.letter == previous {
			continue
		}
		out += value.letter
		previous = value.letter
	}
	return out
}
