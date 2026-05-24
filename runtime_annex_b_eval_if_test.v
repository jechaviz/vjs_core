module veloscript_core

fn test_runtime_group_sequence_returns_last_value_for_indirect_eval() {
	source := 'var x = 0; (0, eval)("x = 7;"); x;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7'
}

fn test_runtime_annex_b_eval_if_else_function_updates_var_binding() {
	source := 'var after; (function() { eval("if (false) function _f() {} else function f() { return \\"declaration\\"; } after = f;"); }()); typeof after + ":" + after();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:declaration'
}
