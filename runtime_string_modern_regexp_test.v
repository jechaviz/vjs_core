module veloscript_core

fn test_runtime_string_trim_start_and_end_cover_ecmascript_whitespace() {
	source := 'var ws = String.fromCodePoint(11) + String.fromCodePoint(12) + String.fromCodePoint(160) + String.fromCodePoint(65279); ((ws + "ok" + ws).trimStart() === "ok" + ws) + ":" + ((ws + "ok" + ws).trimEnd() === ws + "ok");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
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
