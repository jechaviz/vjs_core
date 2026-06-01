module veloscript_core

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
