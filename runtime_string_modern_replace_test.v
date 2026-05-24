module veloscript_core

fn test_runtime_string_replace_all() {
	result := run('"a-b-a".replaceAll("a", "x");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x-b-x'
}

fn test_runtime_string_replace_all_supports_callable_replacements_seed() {
	result := run('var literal = "aba".replaceAll("a", (m, offset, input) => m + offset + input.length); var regex = "a1 b2".replaceAll(/([a-z])([0-9])/g, function (m, l, d, offset, input) { return d + l + offset + input.length; }); literal + ":" + regex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a03ba23:1a05 2b35'
}

fn test_runtime_string_substring_swaps_and_clamps_indexes() {
	result := run('"veloscript".substring(4, 0) + ":" + "veloscript".substring(-4, 4) + ":" + "veloscript".substring(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:velo:script'
}

fn test_runtime_string_substr_start_and_omitted_length_coercion() {
	source := '"veloscript".substr(4) + ":" + "veloscript".substr(-6, 4) + ":" + "veloscript".substr(-100, 4) + ":" + "abcdef".substr(2, undefined) + ":" + "abcdef".substr(undefined, 2);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'script:scri:velo:cdef:ab'
}

fn test_runtime_string_substr_length_and_infinity_coercion() {
	source := '("abcdef".substr(2, NaN) === "") + ":" + ("abcdef".substr(2, 0) === "") + ":" + ("abcdef".substr(2, -1) === "") + ":" + "abcdef".substr(2, Infinity) + ":" + ("abcdef".substr(Infinity, 1) === "") + ":" + "abcdef".substr(-Infinity, 3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:cdef:true:abc'
}
