module veloscript_core

fn test_runtime_concatenates_when_plus_sees_string() {
	result := run('"a" + 1;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1'
}

fn test_runtime_returns_undefined_for_missing_property() {
	result := run('({}).missing;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_if_true_runs_block() {
	result := run('if (true) { document.title = "x"; }', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == 'x'
}

fn test_runtime_if_false_skips_block() {
	result := run('if (false) { document.title = "x"; }', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 0
	assert result.value.display() == 'undefined'
}

fn test_runtime_if_accepts_single_statement_bodies_seed() {
	result := run('function pick(x) { if (x) return 1; else return 2; } pick(false) + ":" + pick(true);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:1'
}

fn test_runtime_if_else_runs_false_branch() {
	result := run('var x = ""; if (false) { x = "yes"; } else { x = "no"; } x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'no'
}

fn test_runtime_while_loop_updates_state() {
	result := run('var i = 3; var sum = 0; while (i) { sum = sum + i; i = i - 1; } sum;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_while_accepts_empty_statement_body() {
	result := run('var i = 0; while ((i += 1) < 3) ; i;', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3'
}
