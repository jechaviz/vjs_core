module veloscript_core

fn test_runtime_closure_array_mutation_persists_between_calls() {
	result := run('function makeShift() { var items = [1, 2]; return function () { return items.shift(); }; } var next = makeShift(); next() + ":" + next();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2'
}

fn test_runtime_closure_reassigned_array_updates_sibling_function() {
	result := run('var log = []; function pushLog() { log.push("new"); } log = []; pushLog(); log.join("|");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'new'
}
