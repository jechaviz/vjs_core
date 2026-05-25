module veloscript_core

fn test_runtime_test262_eval_script_uses_global_scope() {
	source := 'var x = 1; $262.evalScript("x = 3; var y = 4;"); x + ":" + y;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:4'
}

fn test_runtime_test262_eval_script_rejects_lexical_collision_with_annex_b_global_function() {
	source := 'if (true) { function test262Fn() {} } var caught = ""; try { $262.evalScript("var x; let test262Fn;"); } catch (e) { caught = e.name; } var missing = ""; try { x; } catch (e) { missing = e.name; } caught + ":" + missing;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'SyntaxError:ReferenceError'
}

fn test_runtime_test262_eval_script_allows_lexical_collision_with_direct_eval_var() {
	source := 'eval("if (true) { function test262Fn() {} }"); $262.evalScript("let test262Fn = 1;"); test262Fn;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_global_functions_are_readable_non_enumerable() {
	result := run('typeof parseInt + ":" + typeof globalThis.parseFloat + ":" + typeof window.isNaN + ":" + Object.keys(globalThis).includes("parseInt") + ":" + Object.getOwnPropertyNames(globalThis).includes("parseInt");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:false:true'
}

fn test_runtime_global_functions_support_detached_calls() {
	result := run('var p = parseInt; var f = globalThis.parseFloat; var n = window.isNaN; var finite = isFinite; p("42px") + ":" + f("3.5x") + ":" + n(Number("x")) + ":" + finite("5");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:3.5:true:true'
}

fn test_runtime_global_uri_functions_are_readable_non_enumerable() {
	result := run('typeof encodeURI + ":" + typeof globalThis.decodeURI + ":" + typeof window.encodeURIComponent + ":" + Object.keys(globalThis).includes("encodeURI") + ":" + Object.getOwnPropertyNames(globalThis).includes("decodeURIComponent");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:false:true'
}
