module veloscript_core

fn test_runtime_annex_b_block_function_predeclares_and_updates_var_binding() {
	source := '(function() { var before = f; { function f() { return 7; } } return (before === undefined) + ":" + f(); }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:7'
}

fn test_runtime_annex_b_collects_global_block_function_name() {
	program := parse('{ function f() {} }') or {
		assert false, err.msg()
		return
	}
	mut annex_names := []string{}
	append_annex_b_function_names(mut annex_names, program.stmts, [])
	assert annex_names == ['f']
	assert var_declared_names(program.stmts) == []
}

fn test_runtime_annex_b_global_block_function_predeclares_global_property() {
	source := [
		'var global = Function("return this;")();',
		'var before = f;',
		'var desc = Object.getOwnPropertyDescriptor(global, "f");',
		'var pre = Object.prototype.hasOwnProperty.call(global, "f") + ":" + (before === undefined) + ":" + desc.enumerable + ":" + desc.writable + ":" + desc.configurable;',
		'{ function f() { return 7; } }',
		'pre + ":" + typeof f + ":" + f() + ":" + typeof global.f;',
	].join('')
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:false:function:7:function'
}

fn test_runtime_annex_b_global_if_function_predeclares_global_property() {
	source := [
		'var global = Function("return this;")();',
		'var before = f;',
		'var desc = Object.getOwnPropertyDescriptor(global, "f");',
		'var pre = Object.prototype.hasOwnProperty.call(global, "f") + ":" + (before === undefined) + ":" + desc.enumerable + ":" + desc.writable + ":" + desc.configurable;',
		'if (true) function f() { return 8; }',
		'pre + ":" + typeof f + ":" + f() + ":" + typeof global.f;',
	].join('')
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:false:function:8:function'
}

fn test_runtime_annex_b_block_function_updates_existing_function_binding() {
	source := 'var after; (function() { { function f() { return "inner declaration"; } } after = f; function f() { return "outer declaration"; } }()); typeof after + ":" + after();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:inner declaration'
}

fn test_runtime_annex_b_block_function_named_arguments_does_not_replace_arguments_object() {
	source := '(function() { var before = arguments.toString(); var inner = ""; { inner = String(arguments()); function arguments() {} } return before + ":" + inner + ":" + arguments.toString(); }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Arguments]:undefined:[object Arguments]'
}

fn test_runtime_annex_b_direct_eval_global_block_function_keeps_block_binding() {
	source := 'var initialBV, currentBV; eval("{ function f() { initialBV = f; f = 123; currentBV = f; return \\"decl\\"; } }"); f(); initialBV() + ":" + currentBV + ":" + f();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'decl:123:decl'
}

fn test_runtime_annex_b_direct_eval_global_block_function_keeps_test262_binding() {
	source := [
		'var initialBV, currentBV;',
		'eval("{ function f() { initialBV = f; f = 123; currentBV = f; return \\"decl\\"; } }");',
		'f();',
		'assert.sameValue(initialBV(), "decl");',
		'assert.sameValue(currentBV, 123);',
		'assert.sameValue(f(), "decl");',
		'"ok";',
	].join('')
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_annex_b_nested_block_function_does_not_replace_outer_var_binding() {
	source := '(function() { { function f() { return 1; } { function f() { return 2; } } } return f(); }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}
