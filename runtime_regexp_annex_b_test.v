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

fn test_runtime_regexp_annex_b_invalid_control_exec_uses_prototype_path() {
	source := 'var letter = String.fromCharCode(0x0410); var pattern = "\\\\c" + letter; var re = new RegExp(pattern); var exec = RegExp.prototype.exec; (exec.call(re, pattern.substring(1)) === null) + ":" + (exec.call(re, pattern) !== null);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_regexp_annex_b_invalid_control_class_exec_uses_prototype_path() {
	source := 'var letter = "!"; var pattern = "[\\\\c" + letter + "]"; var re = new RegExp(pattern); var exec = RegExp.prototype.exec; var wrapped = String.fromCharCode(letter.charCodeAt(0) % 32); (exec.call(re, wrapped) === null) + ":" + (exec.call(re, "\\\\") !== null) + ":" + (exec.call(re, "c") !== null) + ":" + (exec.call(re, letter) !== null);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true'
}

fn test_runtime_regexp_annex_b_identity_and_octal_escapes() {
	source := '/\\8/.exec("8")[0] + ":" + (/\\30/.exec("\\x18")[0] === "\\x18") + ":" + /\\400/.exec("\\x200")[0] + ":" + (/\\00/.exec("\\x00")[0] === "\\x00") + ":" + /\\300/.exec("\\xc0")[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:true: 0:true:À'
}

fn test_runtime_regexp_annex_b_incomplete_hex_unicode_escapes_are_identity() {
	source := '[/\\x/.test("x"), /\\xa/.test("xa"), /\\u/.test("u"), /\\ua/.test("ua")].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true'
}

fn test_runtime_regexp_unicode_flag_rejects_incomplete_hex_unicode_escapes() {
	source := 'var caught = 0; for (var src of ["\\\\x", "\\\\xa", "\\\\u", "\\\\ua"]) { try { new RegExp(src, "u"); } catch (e) { caught += e.name === "SyntaxError" ? 1 : 10; } } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4'
}

fn test_runtime_regexp_annex_b_class_control_digit_escape() {
	source := '/[\\c00]+/.exec("\\x0f0\\x10\\x11")[0] === "0\\x10";'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_regexp_annex_b_decimal_escape_prefers_high_backreference() {
	source := '/(.)(.)(.)(.)(.)(.)(.)(.)\\8\\8/.exec("0123456777")[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0123456777'
}

fn test_runtime_regexp_annex_b_decimal_escape_prefers_simple_backreference() {
	source := '/(.)\\1/.exec("a\\x01 aa")[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'aa'
}

fn test_runtime_regexp_annex_b_accessors_reject_subclass_constructor_receiver() {
	source := [
		'class MyRegExp extends RegExp {} var dollar = String.fromCharCode(36); var out = []; ',
		'for (var i = 1; i <= 9; i++) { try { MyRegExp[dollar + i]; } catch (e) { out.push(e.name); } } ',
		'try { MyRegExp.input; } catch (e) { out.push(e.name); } ',
		'try { MyRegExp.input = ""; } catch (e) { out.push(e.name); } ',
		'try { MyRegExp[dollar + "_"]; } catch (e) { out.push(e.name); } ',
		'try { MyRegExp[dollar + "_"] = ""; } catch (e) { out.push(e.name); } out.join(":");',
	].join('')
	mut expected := []string{}
	for _ in 0 .. 13 {
		expected << 'TypeError'
	}
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == expected.join(':')
}
