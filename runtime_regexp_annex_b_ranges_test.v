module veloscript_core

fn test_runtime_regexp_annex_b_class_range_rewrite() {
	assert regexp_annex_b_class_range_unions(r'[\d-az]+', '') == r'[0-9az-]+'
	assert regexp_annex_b_class_range_unions(r'[%-\dz]+', '') == r'[%0-9z-]+'
	assert regexp_annex_b_class_range_unions(r'[\s-\dz]+', '') == '[' +
		[u8(` `), 0x09, 0x0a, 0x0b, 0x0c, 0x0d].bytestr() + '0-9z-]+'
}

fn test_runtime_regexp_annex_b_class_ranges_union_non_single_atoms() {
	source := 'var a = /[\\d-az]+/.exec(":a0123456789z-:")[0] === "a0123456789z-"; var b = /[%-\\dz]+/.exec("&%0123456789z-&")[0] === "%0123456789z-"; var c = /[\\s-\\dz]+/.exec("& \\t0123456789z-&")[0] === " \\t0123456789z-"; a + ":" + b + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_regexp_annex_b_quantifiable_assertions() {
	source := 'var text = "a bZ cZZ"; /.(?=Z)*/.exec(text)[0] + ":" + /.(?=Z)+/.exec(text)[0] + ":" + /.(?=Z){2,3}?/.exec(text)[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:b:b'
}

fn test_runtime_regexp_annex_b_quantifiable_negative_assertions() {
	source := 'var text = "aZZZZ bZZZ cZZ dZ e"; /[a-e](?!Z)*/.exec(text)[0] + ":" + /[a-e](?!Z)+/.exec(text)[0] + ":" + /[a-e](?!Z){2,3}?/.exec(text)[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:e:e'
}

fn test_runtime_regexp_character_class_preserves_escaped_brackets() {
	result := run('"A".match(/[0-9A-Za-z_\\$(|)\\[\\]\\/\\\\^]/) !== null;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}
