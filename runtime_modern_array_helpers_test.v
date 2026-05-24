module veloscript_core

fn test_runtime_symbol_is_concat_spreadable_seed() {
	result := run('var object = {"0": "x", "1": "y", length: 2}; Object.defineProperty(object, Symbol.isConcatSpreadable, {value: true}); var array = [1, 2]; Object.defineProperty(array, Symbol.isConcatSpreadable, {value: false}); var out = [0].concat(object, array); out.length + ":" + out[1] + ":" + out[2] + ":" + out[3][0] + ":" + Symbol.isConcatSpreadable.description;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:x:y:1:Symbol.isConcatSpreadable'
}

fn test_runtime_array_sort_default_and_comparator() {
	result := run('var words = ["b", "a", "c"]; var nums = [3, 1, 2]; words.sort().join("-") + ":" + nums.sort((a, b) => a - b).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b-c:1-2-3'
}
