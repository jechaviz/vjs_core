module vjs_core

import time

const runtime_time_guard_interval = 256
const runtime_memory_guard_interval = 64

fn (mut runtime Runtime) tick() ! {
	runtime.steps++
	if runtime.steps > runtime.policy.max_steps {
		return error('step limit exceeded')
	}
	if runtime.policy.max_runtime_ms > 0 && runtime.steps % runtime_time_guard_interval == 0
		&& time.now().unix_milli() - runtime.started_at_ms > i64(runtime.policy.max_runtime_ms) {
		return error('runtime time limit exceeded')
	}
	if runtime.policy.max_process_memory_bytes > 0
		&& runtime.steps >= runtime.process_memory_next_step {
		runtime.guard_process_memory('runtime step ${runtime.steps}')!
	}
}

fn (runtime Runtime) diagnostics(phase string) []string {
	return [
		'veloscript.phase=${phase}',
		'veloscript.steps=${runtime.steps}',
		'veloscript.max_steps=${runtime.policy.max_steps}',
		'veloscript.max_runtime_ms=${runtime.policy.max_runtime_ms}',
		'veloscript.max_source_bytes=${runtime.policy.max_source_bytes}',
		'veloscript.allocated_bytes=${runtime.allocated_bytes}',
		'veloscript.max_string_bytes=${runtime.policy.max_string_bytes}',
		'veloscript.max_array_items=${runtime.policy.max_array_items}',
		'veloscript.max_runtime_alloc_bytes=${runtime.policy.max_runtime_alloc_bytes}',
		'veloscript.peak_process_memory_bytes=${runtime.peak_process_memory_bytes}',
		'veloscript.max_process_memory_bytes=${runtime.policy.max_process_memory_bytes}',
		'veloscript.process_memory_gc_runs=${runtime.process_memory_gc_runs}',
		'veloscript.process_memory_reclaimed_bytes=${runtime.process_memory_reclaimed_bytes}',
		'veloscript.process_memory_pressure_band=${runtime_process_memory_decision(runtime.peak_process_memory_bytes,
			runtime.policy.max_process_memory_bytes).band}',
		'veloscript.process_memory_alloc_sample_bytes=${runtime_process_memory_reservation_sample_bytes_for(runtime.peak_process_memory_bytes,
			runtime.policy.max_process_memory_bytes)}',
		'veloscript.process_memory_next_alloc_check_bytes=${runtime.process_memory_next_alloc_check_bytes}',
		'veloscript.process_memory_next_step=${runtime.process_memory_next_step}',
		'veloscript.template_parts_cache_entries=${runtime.template_parts_cache.len}',
		'veloscript.template_expr_cache_entries=${runtime.template_expr_cache.len}',
		'veloscript.dom_nodes=${runtime.dom.nodes.len}',
		'veloscript.event_listeners=${runtime.live_event_listener_count()}',
	]
}
