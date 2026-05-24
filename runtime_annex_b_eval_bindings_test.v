module veloscript_core

fn test_runtime_annex_b_direct_eval_predeclares_in_function_var_scope() {
	source := 'var init, changed; (function() { eval("init = f; f = 123; changed = f; { function f() { return 7; } }"); }()); (init === undefined) + ":" + changed + ":" + (typeof f);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:123:undefined'
}

fn test_runtime_annex_b_direct_eval_keeps_existing_parameter_binding_until_execution() {
	source := 'var init, after; (function(f) { eval("init = f; { function f() { return 7; } } after = f;"); }(123)); init + ":" + typeof after;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '123:function'
}

fn test_runtime_annex_b_function_body_skips_parameter_collision() {
	source := 'var init, after; (function(f) { init = f; if (true) function f() { return 7; } else function _f() {} after = f; }(123)); init + ":" + after;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '123:123'
}

fn test_runtime_annex_b_direct_eval_skips_lexical_collision() {
	source := 'var init, after; (function() { eval("let f = 123; init = f; { function f() { return 7; } } after = f;"); }()); init + ":" + after;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '123:123'
}
