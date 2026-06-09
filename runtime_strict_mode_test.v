module veloscript_core

fn test_runtime_strict_script_rejects_undeclared_assignment() {
	result := run('"use strict"; missing = 1;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('undeclared name missing')
}

fn test_runtime_non_strict_assignment_keeps_existing_seed_behavior() {
	result := run('missing = 1; missing;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_strict_function_rejects_undeclared_assignment() {
	result := run('function f() { "use strict"; missing = 1; } f();', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('undeclared name missing')
}

fn test_runtime_strict_function_allows_declared_assignment() {
	result := run('function f() { "use strict"; var x = 1; x = 2; return x; } f();', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_strict_assignment_keeps_rhs_abrupt_completion() {
	source := '"use strict"; var caught = ""; try { missing = (3).toFixed(101); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError'
}

fn test_runtime_function_created_in_strict_script_preserves_strict_this() {
	result := run('"use strict"; function f() { return this; } f();', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.kind == .undefined
}
