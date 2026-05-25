module veloscript_core

fn test_runtime_annex_b_for_in_var_initializer_runs_once() {
	source := '(function() { var effects = 0; for (var a = ++effects in {}); return effects + ":" + a; }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1'
}

fn test_runtime_annex_b_for_in_var_initializer_visible_to_rhs_sequence() {
	source := '(function() { var stored; var iterations = 0; for (var a = -1 in stored = a, { a: 0, b: 1, c: 2 }) { ++iterations; } return stored + ":" + iterations; }());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1:3'
}

