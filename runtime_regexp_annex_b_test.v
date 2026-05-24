module veloscript_core

fn test_runtime_regexp_source_escapes_unicode_line_terminators() {
	line_sep := [u8(0xe2), 0x80, 0xa8].bytestr()
	paragraph_sep := [u8(0xe2), 0x80, 0xa9].bytestr()
	assert regexp_source_pattern('a' + line_sep + paragraph_sep + 'b') == 'a\\u2028\\u2029b'
}

fn test_runtime_regexp_source_preserves_bmp_identity_escapes() {
	result := run('var cu = 0x010a; var xx = "\\\\" + String.fromCharCode(cu); var pattern = eval("/" + xx + "/"); pattern.source === xx;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_eval_fast_path_reads_regexp_literals() {
	result := run('var r = eval("/a\\\\/b/i"); r.source + ":" + r.flags + ":" + r.test("A/b");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a\\/b:i:true'
}

fn test_runtime_regexp_annex_b_invalid_control_escape_literal() {
	result := run('var letter = String.fromCharCode(0x10); var source = "\\\\c" + letter; var re = new RegExp(source); (re.exec(source.substring(1)) === null) + ":" + (re.exec(source) !== null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_regexp_annex_b_invalid_control_escape_class() {
	result := run('var source = "[\\\\c]]"; var re = new RegExp(source); (re.exec("\\\\") !== null) + ":" + (re.exec("c") !== null) + ":" + (re.exec("]") !== null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}
