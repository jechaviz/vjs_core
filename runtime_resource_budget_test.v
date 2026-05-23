module veloscript_core

fn budget_policy() RuntimePolicy {
	return RuntimePolicy{
		max_source_bytes:        4096
		max_steps:               10000
		max_runtime_ms:          1000
		max_string_bytes:        64
		max_array_items:         16
		max_runtime_alloc_bytes: 1024
	}
}

fn test_string_repeat_reports_resource_budget() {
	result := run('"x".repeat(128);', empty_dom(), budget_policy())
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('String.prototype.repeat')
}

fn test_array_constructor_reports_resource_budget_before_materializing() {
	result := run('Array(100).length;', empty_dom(), budget_policy())
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('Array constructor')
}

fn test_array_budget_uses_actual_value_footprint() {
	result := run('Array(2).length;', empty_dom(), budget_policy())
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('Array constructor')
}

fn test_typed_array_constructor_reports_resource_budget_before_materializing() {
	result := run('new Uint8Array(100).length;', empty_dom(), budget_policy())
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('Uint8Array constructor')
}

fn test_array_concat_reports_resource_budget_before_materializing_result() {
	result := run('var a = Array(1); var b = Array(1); a.concat(b).length;', empty_dom(), RuntimePolicy{
		max_source_bytes:        4096
		max_steps:               10000
		max_runtime_ms:          1000
		max_string_bytes:        64
		max_array_items:         16
		max_runtime_alloc_bytes: 3000
	})
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('Array.prototype.concat')
}

fn test_repeated_small_calls_stop_on_cumulative_runtime_budget() {
	source := 'function f(){ return "abcd".substr(1, 2); } var out = ""; for (var i = 0; i < 20; i++) { out = f(); } out;'
	result := run(source, empty_dom(), budget_policy())
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('function call f')
	assert result.diagnostics.any(it.starts_with('veloscript.allocated_bytes='))
}

fn test_process_memory_budget_reports_host_memory_pressure() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: 1
	}, empty_dom()) or { panic(err.msg()) }
	runtime.process_memory_baseline_bytes = 1
	runtime.guard_process_memory('forced test allocation') or {
		assert err.msg().contains('process memory budget exceeded')
		return
	}
	assert false
}
