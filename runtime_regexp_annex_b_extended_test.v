module veloscript_core

fn test_runtime_regexp_annex_b_extended_pattern_chars() {
	source := '(/]/.exec(" ]{}")[0]) + ":" + (/{/.exec(" ]{}")[0]) + ":" + (/}/.exec(" ]{}")[0]) + ":" + (/x{o}x/.exec("x{o}x")[0]);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == ']:{:}:x{o}x'
}

