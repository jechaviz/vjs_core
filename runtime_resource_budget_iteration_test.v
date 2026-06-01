module veloscript_core

fn test_array_from_live_array_reports_budget_during_materialization() {
	source := 'var source = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]; Array.from(source, function(x){ return x; }).length;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:         4096
		max_steps:                10000
		max_string_bytes:         1024
		max_array_items:          16
		max_runtime_alloc_bytes:  1048576
		max_process_memory_bytes: 0
	})
	assert !result.ok
	assert result.error.contains('resource budget exceeded'), result.report()
	assert result.error.contains('Array.from live array source'), result.report()
}

fn test_typed_array_from_iterator_reports_budget_during_materialization() {
	source := 'Uint8Array.from("abcdefghijklmnopq").length;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:         4096
		max_steps:                10000
		max_string_bytes:         1024
		max_array_items:          16
		max_runtime_alloc_bytes:  1048576
		max_process_memory_bytes: 0
	})
	assert !result.ok
	assert result.error.contains('resource budget exceeded'), result.report()
	assert result.error.contains('typed array iterator source materialization'), result.report()
}

fn test_repeated_small_calls_stop_on_cumulative_runtime_budget() {
	source := 'function f(){ return "abcd".substr(1, 2); } var out = ""; for (var i = 0; i < 20; i++) { out = f(); } out;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:         4096
		max_steps:                10000
		max_runtime_ms:           1000
		max_string_bytes:         64
		max_array_items:          16
		max_runtime_alloc_bytes:  1024
		max_process_memory_bytes: 0
	})
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('function call f')
	assert result.diagnostics.any(it.starts_with('veloscript.allocated_bytes='))
}
