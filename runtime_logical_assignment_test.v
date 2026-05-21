module veloscript_core

fn test_runtime_logical_or_assignment_is_lazy_for_truthy_values() {
	result := run('var x = "ready"; var calls = 0; function mark() { calls += 1; return "new"; } var y = (x ||= mark()); calls + ":" + x + ":" + y;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:ready:ready'
}

fn test_runtime_logical_or_assignment_writes_falsy_values() {
	result := run('var x = 0; var y = (x ||= 7); x + ":" + y;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:7'
}

fn test_runtime_logical_and_assignment_short_circuits_and_writes() {
	result := run('var a = 0; var b = 2; var calls = 0; function mark() { calls += 1; return 9; } var x = (a &&= mark()); var y = (b &&= mark()); a + ":" + x + ":" + b + ":" + y + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:9:9:1'
}

fn test_runtime_nullish_assignment_preserves_falsy_non_nullish_values() {
	result := run('var a = null; var b = undefined; var c = 0; a ??= "a"; b ??= "b"; c ??= "c"; a + ":" + b + ":" + c;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:b:0'
}

fn test_runtime_logical_assignment_evaluates_index_once() {
	result := run('var a = [0]; var i = 0; function key() { i += 1; return 0; } a[key()] ||= 5; a[0] + ":" + i;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:1'
}

fn test_runtime_logical_assignment_skips_rhs_for_index_truthy_value() {
	result := run('var a = [1]; var i = 0; var calls = 0; function key() { i += 1; return 0; } function rhs() { calls += 1; return 2; } a[key()] ||= rhs(); a[0] + ":" + i + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:0'
}

fn test_runtime_logical_assignment_writes_object_members() {
	result := run('var o = {x: 0}; o.x ||= 4; o.x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4'
}
