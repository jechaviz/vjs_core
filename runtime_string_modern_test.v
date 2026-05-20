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
