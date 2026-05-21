module veloscript_core

fn test_runtime_regexp_test_and_flags() {
	result := run('/velo/.test("veloscript") + ":" + /z/.test("veloscript") + ":" + /velo/i.test("VELO");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true'
}

fn test_runtime_regexp_exec_returns_match_and_groups() {
	result := run('var match = /v(elo)(script)?/.exec("veloscript"); match[0] + ":" + match[1] + ":" + match[2];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript:elo:script'
}

fn test_runtime_regexp_exec_returns_null_on_miss() {
	result := run('/x/.exec("abc") === null;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_regexp_literal_positions_and_division() {
	result := run('function ok() { return /x/.test("x"); } var value = 8 / 2; value + (ok() ? 1 : 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_regexp_source_flags_and_multiline_dotall() {
	result := run('/a.b/s.test("a\\nb") + ":" + /^b/m.test("a\\nb") + ":" + /velo/i.source + ":" + /velo/i.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:velo:i'
}

fn test_runtime_regexp_flag_properties() {
	result := run('var a = /a.b/gims; var b = /x/; a.global + ":" + a.ignoreCase + ":" + a.multiline + ":" + a.dotAll + ":" + a.source + ":" + a.flags + ":" + b.global + ":" + b.ignoreCase + ":" + b.multiline + ":" + b.dotAll;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:a.b:gims:false:false:false:false'
}

fn test_runtime_regexp_constructor_and_callable_forms() {
	result := run('var a = new RegExp("v(elo)", "i"); var b = RegExp(/x/g); var c = RegExp(/x/g, "m"); a.test("VELO") + ":" + a.source + ":" + a.flags + ":" + b.flags + ":" + c.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:v(elo):i:g:m'
}

fn test_runtime_regexp_global_exec_updates_last_index_and_resets() {
	result := run('var r = /a/g; var one = r.exec("baad"); var first = one[0] + "@" + r.lastIndex; var two = r.exec("baad"); var second = two[0] + "@" + r.lastIndex; var none = r.exec("baad"); first + ":" + second + ":" + (none === null) + "@" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a@2:a@3:true@0'
}

fn test_runtime_regexp_global_test_updates_last_index() {
	result := run('var r = /a/g; r.test("ba") + ":" + r.lastIndex + ":" + r.test("ba") + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2:false:0'
}
