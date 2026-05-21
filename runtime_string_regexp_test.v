module veloscript_core

fn test_runtime_string_replace_expands_basic_tokens_for_string_needle() {
	result := run('"abcabc".replace("bc", "[$&]-$$-$1-$9");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a[bc]-$-$1-$9abc'
}

fn test_runtime_string_replace_expands_regexp_capture_tokens() {
	result := run('"abc123".replace(/([a-z]+)([0-9]+)/, "$2:$1:$&:$$:$3");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '123:abc:abc123:$:$3'
}

fn test_runtime_string_replace_expands_tokens_for_global_regexp_matches() {
	result := run('"ab cd".replace(/([a-z])([a-z])/g, "$2$1-$&");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ba-ab dc-cd'
}
