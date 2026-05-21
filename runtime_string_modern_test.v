module veloscript_core

fn test_runtime_string_at_supports_negative_indexes() {
	result := run('"abc".at(-1) + ":" + "abc".at(9);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'c:undefined'
}

fn test_runtime_string_repeat() {
	result := run('"ab".repeat(3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ababab'
}

fn test_runtime_string_padding_helpers() {
	result := run('"7".padStart(3, "0") + ":" + "7".padEnd(3, "0") + ":" + "x".padStart(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '007:700:   x'
}

fn test_runtime_string_replace_all() {
	result := run('"a-b-a".replaceAll("a", "x");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x-b-x'
}

fn test_runtime_string_substring_swaps_and_clamps_indexes() {
	result := run('"veloscript".substring(4, 0) + ":" + "veloscript".substring(-4, 4) + ":" + "veloscript".substring(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:velo:script'
}

fn test_runtime_string_locale_compare_seed() {
	result := run('"abc".localeCompare("abc") + ":" + ("abc".localeCompare("abd") < 0) + ":" + ("abd".localeCompare("abc") > 0) + ":" + ("ab".localeCompare("abc") < 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:true:true:true'
}

fn test_runtime_string_trim_start_and_end_aliases() {
	result := run('"  velo  ".trimStart() + ":" + "  velo  ".trimEnd() + ":" + "\\t ok \\n".trimLeft().trimRight();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo  :  velo:ok'
}

fn test_runtime_string_match_search_replace_regexp() {
	result := run('var m = "veloscript".match(/v(elo)/); m[0] + ":" + m[1] + ":" + "veloscript".search(/script/) + ":" + "veloscript".replace(/velo/, "java");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:elo:4:javascript'
}

fn test_runtime_string_match_and_replace_global_regexp() {
	result := run('var m = "ababa".match(/a./g); m.length + ":" + m[0] + ":" + m[1] + ":" + ("ababa".match(/z/g) === null) + ":" + "ababa".replace(/a/g, "x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:ab:ab:true:xbxbx'
}

fn test_runtime_string_match_search_replace_literals() {
	result := run('"abcabc".match("bc")[0] + ":" + "abcabc".search("ca") + ":" + "abcabc".replace("bc", "xx");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bc:2:axxabc'
}

fn test_runtime_string_last_index_of() {
	result := run('"ababa".lastIndexOf("ba") + ":" + "ababa".lastIndexOf("ba", 2) + ":" + "ababa".lastIndexOf("z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:1:-1'
}

fn test_runtime_string_concat_value_of_and_to_string() {
	result := run('"velo".concat("script", 1) + ":" + "x".valueOf() + ":" + "y".toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript1:x:y'
}

fn test_runtime_string_split_limit_empty_and_undefined_separator() {
	result := run('"a,b,c".split(",", 2).join("-") + ":" + "abc".split("", 2).join("-") + ":" + "abc".split(undefined).join("-") + ":" + "abc".split("b", 0).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:a-b:abc:0'
}
