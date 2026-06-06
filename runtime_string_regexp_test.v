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

fn test_runtime_string_match_global_regexp_returns_full_matches() {
	result := run('var m = "ababa".match(/a./g); m.length + ":" + m[0] + ":" + m[1] + ":" + ("ababa".match(/z/g) === null);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:ab:ab:true'
}

fn test_runtime_string_replace_supports_callable_replacements_seed() {
	result := run('var literal = "aba".replace("b", (m, offset, input) => m + offset + input.length); var regex = "a1 b2".replace(/([a-z])([0-9])/g, function (m, l, d, offset, input) { return d + l + offset + input.length; }); var named = "a1".replace(/(?<letter>[a-z])(?<digit>[0-9])/, function (m, l, d, offset, input, groups) { return groups.digit + groups.letter + ":" + input; }); var tokens = "ab".replace(/(a)(b)/, () => "$2$1"); literal + ":" + regex + ":" + named + ":" + tokens;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab13a:1a05 2b35:1a:a1:$2$1'
}

fn test_runtime_string_match_all_returns_array_backed_iterable_with_captures() {
	result := run('var matches = Array.from("ab12 cd34".matchAll(/([a-z]+)([0-9]+)/g)); matches.length + ":" + matches[0][0] + ":" + matches[0][1] + ":" + matches[1][2] + ":" + matches[0].index + ":" + matches[1].input + ":" + (matches[0].groups === undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:ab12:ab:34:0:ab12 cd34:true'
}

fn test_runtime_regexp_named_groups_and_indices_seed() {
	result := run('var match = /(?<word>velo)([0-9]+)(?<tail>js)/d.exec("velo42js"); match.groups.word + ":" + match[2] + ":" + match.groups.tail + ":" + match.indices.groups.word.join("-") + ":" + match.indices.groups.tail.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:42:js:0-4:6-8'
}

fn test_runtime_string_match_all_preserves_has_indices_seed() {
	result := run('var matches = Array.from("a1 b2".matchAll(/(?<letter>[a-z])(?<digit>[0-9])/dg)); matches.length + ":" + matches[0].indices[0].join("-") + ":" + matches[0].indices[2].join("-") + ":" + matches[1].indices[0].join("-") + ":" + matches[0].indices.groups.letter.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:0-2:1-2:3-5:0-1'
}

fn test_runtime_string_replace_named_capture_token_seed() {
	result := run('"a1 b2".replace(/(?<letter>[a-z])(?<digit>[0-9])/g, "$<digit>$<letter>");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1a 2b'
}

fn test_runtime_string_replace_all_regexp_seed() {
	result := run('"a1 b2".replaceAll(/(?<letter>[a-z])(?<digit>[0-9])/g, "$<digit>$<letter>");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1a 2b'
}

fn test_runtime_string_replace_all_requires_global_regexp_seed() {
	result := run('"aa".replaceAll(/a/, "x");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('global RegExp')
}

fn test_runtime_string_match_all_requires_global_regexp() {
	result := run('"ab".matchAll(/a/);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('global RegExp')
}

fn test_runtime_string_match_all_literal_and_original_regexp_cursor() {
	result := run('var r = /a/g; r.exec("ba"); var before = r.lastIndex; var m = Array.from("banana".matchAll("a")); before + ":" + r.lastIndex + ":" + m.length + ":" + m[0].index + ":" + m[2].input;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:2:3:1:banana'
}

fn test_runtime_string_pattern_methods_use_to_string_conversion() {
	source := 'var calls = 0; function pattern(x) { return { toString: function() { calls++; return x; } }; } var replacement = { toString: function() { calls++; return "X"; } }; var split = "abc".split(pattern("b")).join("|"); var match = "abc".match(pattern("b"))[0]; var search = "abc".search(pattern("c")); var replaced = "abc".replace(pattern("b"), replacement); var all = "aba".replaceAll(pattern("a"), "X"); var callback = "abc".replace("b", function() { return { toString: function() { calls++; return "Y"; } }; }); split + ":" + match + ":" + search + ":" + replaced + ":" + all + ":" + callback + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a|c:b:2:aXc:XbX:aYc:7'
}

fn test_runtime_string_pattern_methods_reject_symbol_to_string() {
	source := 'var names = []; var checks = [function() { return "abc".match(Symbol("m")); }, function() { return "abc".matchAll(Symbol("m")); }, function() { return "abc".search(Symbol("m")); }, function() { return "abc".replace(Symbol("m"), "x"); }, function() { return "abc".replace("a", Symbol("r")); }, function() { return "abc".split(Symbol("m")); }, function() { return "abc".replaceAll(Symbol("m"), "x"); }, function() { return "abc".replaceAll("a", Symbol("r")); }]; for (var check of checks) { try { check(); } catch (e) { names.push(e.name); } } names.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError,TypeError,TypeError,TypeError,TypeError,TypeError,TypeError'
}
