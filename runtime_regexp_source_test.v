module veloscript_core

fn test_runtime_regexp_rejects_unicode_and_unicode_sets_together() {
	result := run('new RegExp("x", "uv");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('mutually exclusive')
}

fn test_runtime_regexp_global_sticky_cursor() {
	result := run('var r = /a/gy; r.exec("a"); var one = r.exec("baad"); var first = one[0] + "@" + r.lastIndex; var two = r.exec("baad"); first + ":" + two[0] + "@" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a@2:a@3'
}

fn test_runtime_regexp_empty_source_and_to_string() {
	result := run('var r = new RegExp("", "im"); r.source + ":" + r.toString() + ":" + r.test("x") + ":" + r.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '(?:):/(?:)/im:true:im'
}

fn test_runtime_regexp_source_and_to_string_escape_slashes() {
	result := run('var a = new RegExp("a/b", "i"); var b = /a\\/b/g; a.source + ":" + a.toString() + ":" + b.source + ":" + b.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a\\/b:/a\\/b/i:a\\/b:/a\\/b/g'
}

fn test_runtime_regexp_source_and_to_string_escape_line_terminators() {
	result := run('var lf = new RegExp("\\n", "m"); var cr = new RegExp("\\r"); lf.source + ":" + lf.toString() + ":" + cr.source + ":" + cr.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '\\n:/\\n/m:\\r:/\\r/'
}
