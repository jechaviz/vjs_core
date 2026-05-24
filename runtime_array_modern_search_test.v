module veloscript_core

fn test_runtime_array_find_last_helpers_empty_and_no_match_edges() {
	result := run('var none = [1, 2].findLast(x => x > 9); var noneIndex = [1, 2].findLastIndex(x => x > 9); var empty = [].findLast(x => true); var emptyIndex = [].findLastIndex(x => true); none + ":" + noneIndex + ":" + empty + ":" + emptyIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:-1:undefined:-1'
}

fn test_runtime_array_includes_uses_same_value_zero() {
	result := run('[Number("x")].includes(Number("x")) + ":" + [0].includes(-0) + ":" + [1].includes("1");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_includes_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2]; a.includes(2, 2) + ":" + a.includes(2, -2) + ":" + a.includes(1, -99) + ":" + a.includes(1, Infinity) + ":" + a.includes(1, Number("x")) + ":" + a.includes(2, "2");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:false:true:true'
}

fn test_runtime_array_index_of_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2]; a.indexOf(2, 2) + ":" + a.indexOf(2, -2) + ":" + a.indexOf(1, -99) + ":" + a.indexOf(1, Infinity) + ":" + a.indexOf(1, Number("x")) + ":" + a.indexOf(Number("x"));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:3:0:-1:0:-1'
}

fn test_runtime_array_last_index_of_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2, 1]; a.lastIndexOf(2, 2) + ":" + a.lastIndexOf(2, -2) + ":" + a.lastIndexOf(1, -99) + ":" + a.lastIndexOf(1, Infinity) + ":" + a.lastIndexOf(1, Number("x")) + ":" + a.lastIndexOf(1, -Infinity);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3:-1:4:0:-1'
}

fn test_runtime_array_copy_helpers_do_not_mutate_receiver() {
	result := run('var a = [3, 1, 2]; var sorted = a.toSorted((x, y) => x - y); var reversed = a.toReversed(); a.join("-") + ":" + sorted.join("-") + ":" + reversed.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:2-1-3'
}

fn test_runtime_array_default_sort_places_undefined_last() {
	result := run('var a = ["z", undefined, "a"]; var sorted = a.toSorted(); var b = ["z", undefined, "a"]; b.sort(); sorted.join("|") + ":" + (sorted[2] === undefined) + ":" + a.join("|") + ":" + b.join("|") + ":" + (b[2] === undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a|z|:true:z||a:a|z|:true'
}

fn test_runtime_array_default_sort_uses_array_to_string_key() {
	result := run('var sorted = [[undefined], ["b"], ["a"]].toSorted(); String(sorted[0][0]) + ":" + sorted[1][0] + ":" + sorted[2][0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:a:b'
}
