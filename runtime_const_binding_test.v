module veloscript_core

fn test_runtime_const_rejects_direct_reassignment() {
	result := run('const x = 1; x = 2;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('assignment to const name x')
}

fn test_runtime_const_rejects_compound_reassignment() {
	result := run('const x = 1; x += 2;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('assignment to const name x')
}

fn test_runtime_let_allows_reassignment() {
	result := run('let x = 1; x = 2; x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_const_object_member_update_keeps_seed_mutation_behavior() {
	result := run('const a = [1]; a.push(2); a.join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2'
}
