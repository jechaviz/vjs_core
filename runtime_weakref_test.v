module veloscript_core

fn test_runtime_weak_ref_deref_returns_target() {
	result := run('var target = {value: 7}; var ref = new WeakRef(target); ref.deref().value;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_weak_ref_rejects_primitive_target() {
	result := run('new WeakRef(1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('WeakRef target must be an object')
}

fn test_runtime_finalization_registry_register_unregister_seed() {
	result := run('var token = {}; var target = {}; var registry = new FinalizationRegistry(function () {}); registry.register(target, "held", token); registry.unregister(token);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_finalization_registry_rejects_non_callable_cleanup() {
	result := run('new FinalizationRegistry(1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('cleanup callback must be a function')
}

fn test_runtime_finalization_registry_rejects_primitive_target() {
	result := run('var registry = new FinalizationRegistry(function () {}); registry.register(1, "held");',
		empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('FinalizationRegistry target key must be an object')
}
