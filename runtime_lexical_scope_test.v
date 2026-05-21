module veloscript_core

fn test_runtime_let_is_block_scoped() {
	result := run('var x = 1; { let x = 2; } x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_let_binding_does_not_leak_from_block() {
	result := run('{ let hidden = 7; } typeof hidden;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_var_still_escapes_block_to_function_scope() {
	result := run('{ var leaked = 3; } leaked;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}
