module veloscript_core

struct ArraySortRun {
	start int
	end   int
}

fn (mut runtime Runtime) sort_array_items(mut items []Value, comparator Value) ! {
	if items.len < 32 {
		runtime.sort_array_items_insertion(mut items, 0, items.len, comparator)!
		return
	}
	mut runs := runtime.array_sort_natural_runs(items, comparator)!
	if runtime.throwing || runs.len <= 1 {
		return
	}
	mut scratch := items.clone()
	for runs.len > 1 {
		mut merged_runs := []ArraySortRun{cap: (runs.len + 1) / 2}
		mut index := 0
		for index < runs.len {
			if index + 1 >= runs.len {
				merged_runs << runs[index]
				break
			}
			left := runs[index]
			right := runs[index + 1]
			runtime.merge_array_sort_runs(items, mut scratch, left.start, right.start, right.end,
				comparator)!
			if runtime.throwing {
				return
			}
			for cursor in left.start .. right.end {
				items[cursor] = scratch[cursor]
			}
			merged_runs << ArraySortRun{
				start: left.start
				end:   right.end
			}
			index += 2
		}
		runs = merged_runs.clone()
	}
}

fn (mut runtime Runtime) array_sort_natural_runs(items []Value, comparator Value) ![]ArraySortRun {
	mut runs := []ArraySortRun{}
	mut start := 0
	for index in 1 .. items.len {
		comparison := runtime.array_sort_compare_values(items[index - 1], items[index], comparator)!
		if runtime.throwing {
			return runs
		}
		if comparison > 0 {
			runs << ArraySortRun{
				start: start
				end:   index
			}
			start = index
		}
	}
	runs << ArraySortRun{
		start: start
		end:   items.len
	}
	return runs
}

fn (mut runtime Runtime) sort_array_items_insertion(mut items []Value, start int, end int, comparator Value) ! {
	for index in start + 1 .. end {
		current := items[index]
		mut cursor := index - 1
		for cursor >= start {
			comparison := runtime.array_sort_compare_values(items[cursor], current, comparator)!
			if runtime.throwing {
				return
			}
			if comparison <= 0 {
				break
			}
			items[cursor + 1] = items[cursor]
			if cursor == 0 {
				cursor = -1
			} else {
				cursor--
			}
		}
		items[cursor + 1] = current
	}
}

fn (mut runtime Runtime) merge_array_sort_runs(items []Value, mut scratch []Value, start int, mid int, end int, comparator Value) ! {
	if mid >= end {
		for index in start .. end {
			scratch[index] = items[index]
		}
		return
	}
	mut left := start
	mut right := mid
	mut out := start
	for left < mid && right < end {
		comparison := runtime.array_sort_compare_values(items[left], items[right], comparator)!
		if runtime.throwing {
			return
		}
		if comparison <= 0 {
			scratch[out] = items[left]
			left++
		} else {
			scratch[out] = items[right]
			right++
		}
		out++
	}
	for left < mid {
		scratch[out] = items[left]
		left++
		out++
	}
	for right < end {
		scratch[out] = items[right]
		right++
		out++
	}
}
