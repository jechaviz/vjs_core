module veloscript_core

fn test_runtime_array_find_last_helpers_scan_from_end() {
	result := run('var a = [1, 2, 3, 4]; a.findLast(x => x < 4) + ":" + a.findLastIndex(x => x < 4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2'
}
