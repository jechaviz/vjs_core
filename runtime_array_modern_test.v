module veloscript_core

fn test_runtime_array_at_supports_negative_indexes() {
	result := run('[10, 20, 30].at(-1) + ":" + [10].at(2);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '30:undefined'
}

fn test_runtime_array_flat_map_maps_and_flattens_one_level() {
	result := run('[1, 2, 3].flatMap(x => [x, x * 2]).join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-2-4-3-6'
}

fn test_runtime_array_find_last_helpers_scan_from_end() {
	result := run('var a = [1, 2, 3, 4]; a.findLast(x => x < 4) + ":" + a.findLastIndex(x => x < 4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2'
}

fn test_runtime_array_copy_helpers_do_not_mutate_receiver() {
	result := run('var a = [3, 1, 2]; var sorted = a.toSorted((x, y) => x - y); var reversed = a.toReversed(); a.join("-") + ":" + sorted.join("-") + ":" + reversed.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:2-1-3'
}

fn test_runtime_array_to_spliced_returns_copy() {
	result := run('var a = [1, 2, 3, 4]; var b = a.toSpliced(1, 2, "x", "y"); var c = a.toSpliced(1); var d = ["a", "b", "c"].toSpliced(-1, 1, "z"); a.join("-") + ":" + b.join("-") + ":" + c.join("-") + ":" + d.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4:1-x-y-4:1:abz'
}

fn test_runtime_array_with_returns_copy() {
	result := run('var a = ["a", "b", "c"]; var b = a.with(-1, "z"); a.join("") + ":" + b.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'abc:abz'
}
