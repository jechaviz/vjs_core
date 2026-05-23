module veloscript_core

fn test_runtime_annex_b_block_function_predeclares_and_updates_var_binding() {
	source := '(function() { var before = f; { function f() { return 7; } } return (before === undefined) + ":" + f(); }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:7'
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

fn test_runtime_annex_b_direct_eval_skips_nested_block_lexical_collision() {
	source := 'var seen = ""; (function() { eval("{ let f = 123; { function f() { return 7; } } } try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_annex_b_direct_eval_skips_for_lexical_collision() {
	source := 'var seen = ""; (function() { eval("for (let f; ; ) {{ function f() { return 7; } } break; } try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_annex_b_direct_eval_skips_for_in_lexical_collision() {
	source := 'var seen = ""; (function() { eval("for (let f in { key: 0 }) {{ function f() { return 7; } }} try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_undefined_identifier_throws_reference_error() {
	source := 'var name = ""; try { missingBinding; } catch (e) { name = e.name; } name + ":" + typeof missingBinding;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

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
