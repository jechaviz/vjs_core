module veloscript_core

fn test_process_memory_decision_adapts_step_and_reservation_sample() {
	limit := u64(512 * 1024 * 1024)
	normal := runtime_process_memory_decision(0, limit)
	warm := runtime_process_memory_decision(runtime_process_memory_threshold(limit,
		runtime_process_memory_target_percent), limit)
	pressure := runtime_process_memory_decision(runtime_process_memory_threshold(limit,
		runtime_process_memory_warn_percent), limit)
	critical := runtime_process_memory_decision(limit, limit)

	assert normal.band == 'normal'
	assert warm.band == 'warm'
	assert pressure.band == 'pressure'
	assert critical.band == 'critical'
	assert normal.step_interval > warm.step_interval
	assert warm.step_interval > pressure.step_interval
	assert pressure.step_interval > critical.step_interval
	assert normal.reservation_sample_bytes > warm.reservation_sample_bytes
	assert warm.reservation_sample_bytes > pressure.reservation_sample_bytes
	assert critical.reservation_sample_bytes == 1
}

fn test_process_memory_reservation_guard_uses_cached_watermark() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: u64(512 * 1024 * 1024)
	}, empty_dom()) or { panic(err.msg()) }
	runtime.schedule_process_memory_reservation_guard(32)
	runtime.allocated_bytes = runtime.process_memory_checked_alloc_bytes
	sample := runtime_process_memory_reservation_sample_bytes_for(runtime.peak_process_memory_bytes,
		runtime.policy.max_process_memory_bytes)

	assert runtime.process_memory_checked_alloc_bytes == 32
	assert runtime.process_memory_next_alloc_check_bytes == 32 + sample
	assert !runtime.process_memory_reservation_guard_due(sample - 1)
	assert runtime.process_memory_reservation_guard_due(sample)
}

fn test_process_memory_diagnostics_report_reservation_watermark() {
	mut runtime := new_runtime(RuntimePolicy{
		max_process_memory_bytes: u64(512 * 1024 * 1024)
	}, empty_dom()) or { panic(err.msg()) }
	runtime.schedule_process_memory_reservation_guard(64)
	diagnostics := runtime.diagnostics('test')

	assert diagnostics.any(it.starts_with('veloscript.process_memory_alloc_sample_bytes='))
	assert diagnostics.any(it.starts_with('veloscript.process_memory_next_alloc_check_bytes='))
}
