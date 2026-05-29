module veloscript_core

fn test_runtime_continue_skips_to_next_iteration() {
	result := run('var i = 0; var s = 0; while (i < 4) { i++; if (i === 2) { continue; } s += i; } s;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_do_while_runs_once() {
	result := run('var i = 0; do { i++; } while (false); i;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_hoists_function_declaration() {
	result := run('var r = add(2, 5); function add(a, b) { return a + b; } r;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_invokes_function_expression() {
	result := run('(function f(x) { return x <= 1 ? 1 : x * f(x - 1); })(4) + ":" + typeof f;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '24:undefined'
}

fn test_runtime_typeof_and_conditional_operator() {
	result := run('typeof missing === "undefined" ? "ok" : "bad";', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok'
}

fn test_runtime_assignment_expression_returns_value() {
	result := run('var x = 0; var y = (x = 4); x + y;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_call_assignment_target_throws_reference_error_before_rhs() {
	source := 'var fCalled = false; var valueOfCalled = false; var gCalled = false; function f() { fCalled = true; return { valueOf: function() { valueOfCalled = true; return 1; } }; } function g() { gCalled = true; return 1; } var caught = ""; try { f() = g(); } catch (e) { caught = e.name; } caught + ":" + fCalled + ":" + valueOfCalled + ":" + gCalled;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:true:false:false'
}
