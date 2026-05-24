module veloscript_core

fn test_runtime_weak_collections_reject_strong_collection_methods() {
	result := run('new WeakSet().clear();', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('unsupported WeakSet.prototype.clear')
}
