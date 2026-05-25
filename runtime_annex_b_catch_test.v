module veloscript_core

fn test_runtime_annex_b_catch_destructuring_skips_colliding_block_function_var_binding() {
	source := 'eval("try { throw {f: 1}; } catch ({ f }) {{ function f() { return 7; } }} typeof f;");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined'
}

fn test_runtime_annex_b_simple_catch_allows_block_function_var_binding() {
	source := 'eval("try { throw 1; } catch (f) { if (true) function f() { return 9; } } typeof f + \\":\\" + f();");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:9'
}

fn test_runtime_annex_b_eval_try_catch_nested_block_updates_outer_function_binding() {
	source := 'var result; (function() { result = eval("var before = f; try { throw null; } catch (f) {{ function f() { return 123; } }} typeof before + \\":\\" + typeof f + \\":\\" + f();"); }()); result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:function:123'
}

fn test_runtime_annex_b_if_function_with_empty_else_statement() {
	source := 'eval("if (true) function f() { return 5; } else ; typeof f + \\":\\" + f();");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:5'
}

fn test_runtime_var_hoisting_reaches_catch_body_before_strict_assignment() {
	source := '"use strict"; foo = "prior"; try { throw new Error(); } catch (foo) { var foo = "catch"; } foo;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'prior'
}
