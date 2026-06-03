module veloscript_core

fn test_runtime_regexp_global_exec_updates_last_index_and_resets() {
	result := run('var r = /a/g; var one = r.exec("baad"); var first = one[0] + "@" + r.lastIndex; var two = r.exec("baad"); var second = two[0] + "@" + r.lastIndex; var none = r.exec("baad"); first + ":" + second + ":" + (none === null) + "@" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a@2:a@3:true@0'
}

fn test_runtime_regexp_identity_and_alias_last_index() {
	source := 'var a = /x/g; var same = a; var b = /x/g; var c = new RegExp("x", "g"); var d = RegExp("x", "g"); var r = Reflect.construct(RegExp, ["x", "g"]); var s = Reflect.construct(RegExp, ["x", "g"]); var before = [a === same, a === b, Object.is(a, same), Object.is(a, b), c === d, r === s].join(":"); a.exec("xx"); before + ":" + same.lastIndex + ":" + (a === same);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true:false:false:false:1:true'
}

fn test_runtime_regexp_global_test_updates_last_index() {
	result := run('var r = /a/g; r.test("ba") + ":" + r.lastIndex + ":" + r.test("ba") + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2:false:0'
}

fn test_runtime_regexp_exec_and_test_default_to_undefined_input_seed() {
	result := run('var hit = /undefined/.exec(); var r = /d/g; r.exec(); /undefined/.test() + ":" + (/x/.exec() === null) + ":" + hit[0] + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:undefined:3'
}

fn test_runtime_regexp_has_indices_exec_seed() {
	result := run('var m = /v(elo)/d.exec("velo"); m.indices[0].join("-") + ":" + m.indices[1].join("-") + ":" + (m.indices.groups === undefined) + ":" + /x/d.hasIndices + ":" + new RegExp("x", "d").flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-4:1-4:true:true:d'
}

fn test_runtime_regexp_compile_reinitializes_receiver() {
	result := run('var r = /abc/gim; var alias = r; r.lastIndex = 23; var same = r.compile(/def/i); (same === r) + ":" + (alias === r) + ":" + alias.lastIndex + ":" + r.toString() + ":" + r.test("DEF");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:0:/def/i:true'
}
