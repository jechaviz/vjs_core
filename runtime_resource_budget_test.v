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

fn test_typed_array_join_reports_string_budget() {
	policy := RuntimePolicy{
		max_source_bytes:        4096
		max_steps:               10000
		max_string_bytes:        4
		max_array_items:         16
		max_runtime_alloc_bytes: 100000
	}
	result := run('new Uint8Array([1, 2, 3]).join("-");', empty_dom(), policy)
	assert !result.ok
	assert result.error.contains('resource budget exceeded')
	assert result.error.contains('TypedArray.prototype.join')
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

fn test_process_memory_reservation_sampling_scales_with_budget() {
	assert runtime_process_memory_reservation_sample_bytes(1) == 1
	assert runtime_process_memory_reservation_sample_bytes(u64(1024) * 1024) == 10485
	assert runtime_process_memory_reservation_sample_bytes(u64(512) * 1024 * 1024) == 1048576
}

fn test_process_memory_reservation_guard_defers_small_allocations() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: u64(100) * 1024 * 1024
	}, empty_dom()) or { panic(err.msg()) }
	runtime.process_memory_checked_at_ms = 1
	runtime.schedule_process_memory_reservation_guard(0)
	runtime.allocated_bytes = runtime.process_memory_checked_alloc_bytes
	sample_bytes :=
		runtime_process_memory_reservation_sample_bytes(runtime.policy.max_process_memory_bytes)
	assert !runtime.process_memory_reservation_guard_due(sample_bytes - 1)
	assert runtime.process_memory_reservation_guard_due(sample_bytes)
}

fn test_process_memory_backpressure_uses_bounded_step_intervals() {
	normal := runtime_process_memory_decision(100, 1000)
	warm := runtime_process_memory_decision(700, 1000)
	pressure := runtime_process_memory_decision(850, 1000)
	critical := runtime_process_memory_decision(1000, 1000)
	assert normal.band == 'normal'
	assert normal.step_interval == runtime_process_memory_normal_step_interval
	assert !normal.should_collect
	assert warm.band == 'warm'
	assert warm.step_interval == runtime_process_memory_warm_step_interval
	assert warm.should_collect
	assert pressure.band == 'pressure'
	assert pressure.step_interval == runtime_process_memory_pressure_step_interval
	assert pressure.should_collect
	assert critical.band == 'critical'
	assert critical.step_interval == runtime_process_memory_critical_step_interval
	assert critical.should_collect
}

fn test_process_memory_scheduler_extends_normal_hot_loop_sampling() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: 1000
	}, empty_dom()) or { panic(err.msg()) }
	runtime.steps = 64
	runtime.schedule_process_memory_guard(100, 1000)
	assert runtime.process_memory_next_step == 64 + runtime_process_memory_normal_step_interval
	runtime.schedule_process_memory_guard(900, 1000)
	assert runtime.process_memory_next_step == 64 + runtime_process_memory_pressure_step_interval
}

fn test_process_memory_collect_compacts_unrooted_iterator_side_tables() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: u64(100) * 1024 * 1024
	}, empty_dom()) or { panic(err.msg()) }
	_ := runtime.iterator_object_from_items([number_value(1)])
	_ := runtime.iterator_factory_value([number_value(2)])
	assert runtime.iterator_slots.len == 1
	assert !runtime.iterator_slots[0].done
	assert runtime.iterator_factory_slots.len == 1
	assert runtime.iterator_factory_slots[0].items.len == 1
	runtime.collect_process_memory_growth(0)
	assert runtime.iterator_slots[0].done
	assert runtime.iterator_factory_slots[0].items.len == 0
}
