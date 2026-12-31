module vjs_core

import runtime as host_runtime
import time

// V keeps each map's header on the heap, behind the 8 bytes `sizeof(Value)` counts. A value
// carries six (fields, hidden, proto_fields, proto_hidden, closure, methods); without them
// the memory budget let several times more through than it was set to.
const v_map_header_bytes = 120
const runtime_value_estimated_bytes = int(sizeof(Value)) + 6 * v_map_header_bytes
const runtime_activation_estimated_bytes = 384
const runtime_process_memory_sample_ms = 100
const runtime_process_memory_collect_ms = 250
const runtime_process_memory_alloc_sample_min_bytes = 65536
const runtime_process_memory_alloc_sample_max_bytes = 1048576
const runtime_process_memory_alloc_sample_percent = u64(1)

fn (mut runtime Runtime) guarded_string_value(text string, label string) !Value {
	runtime.guard_string_bytes(text.len, label)!
	return string_value(text)
}

fn (mut runtime Runtime) guarded_array_value(items []Value, label string) !Value {
	runtime.guard_array_items(items.len, label)!
	return array_value(items)
}

fn (mut runtime Runtime) guard_string_bytes(bytes int, label string) ! {
	if bytes < 0 {
		return error('resource budget exceeded: ${label} requested a negative string size')
	}
	limit := runtime.policy.max_string_bytes
	if limit > 0 && bytes > limit {
		return error(resource_budget_message(label, bytes, limit, 'string bytes'))
	}
	runtime.reserve_runtime_bytes(bytes, label)!
}

fn (mut runtime Runtime) guard_string_append_bytes(current int, incoming int, label string) !int {
	if current < 0 || incoming < 0 {
		return error('resource budget exceeded: ${label} requested a negative string size')
	}
	if incoming == 0 {
		return current
	}
	limit := runtime.policy.max_string_bytes
	if limit > 0 && (current > limit || incoming > limit - current) {
		requested := if current > limit { current } else { current + incoming }
		return error(resource_budget_message(label, requested, limit, 'string bytes'))
	}
	runtime.reserve_runtime_bytes(incoming, label)!
	return current + incoming
}

fn (mut runtime Runtime) guard_string_product_bytes(unit_bytes int, count int, label string) !int {
	if unit_bytes < 0 || count < 0 {
		return error('resource budget exceeded: ${label} requested a negative string size')
	}
	if unit_bytes == 0 || count == 0 {
		return 0
	}
	limit := runtime.active_string_budget_limit()
	if limit > 0 && count > limit / unit_bytes {
		return error(resource_budget_message(label, unit_bytes * (limit / unit_bytes + 1), limit,
			'string bytes'))
	}
	bytes := unit_bytes * count
	runtime.guard_string_bytes(bytes, label)!
	return bytes
}

fn (mut runtime Runtime) guard_array_items(items int, label string) ! {
	if items < 0 {
		return error('resource budget exceeded: ${label} requested a negative array length')
	}
	limit := runtime.policy.max_array_items
	if limit > 0 && items > limit {
		return error(resource_budget_message(label, items, limit, 'array items'))
	}
	runtime.reserve_runtime_bytes(items * runtime_value_estimated_bytes, label)!
}

fn (mut runtime Runtime) guard_array_next_item(index int, label string) ! {
	if index < 0 {
		return error('resource budget exceeded: ${label} requested a negative array index')
	}
	next_items := index + 1
	limit := runtime.policy.max_array_items
	if limit > 0 && next_items > limit {
		return error(resource_budget_message(label, next_items, limit, 'array items'))
	}
	runtime.reserve_runtime_bytes(runtime_value_estimated_bytes, label)!
}

fn (mut runtime Runtime) guard_function_activation(arg_count int, closure_count int, label string) ! {
	runtime.reserve_runtime_bytes(runtime_activation_estimated_bytes +
		(arg_count + closure_count) * runtime_value_estimated_bytes, label)!
}

fn (mut runtime Runtime) reserve_runtime_bytes(bytes int, label string) ! {
	runtime.guard_process_memory_for_reservation(bytes, label)!
	if bytes <= 0 || runtime.policy.max_runtime_alloc_bytes <= 0 {
		if bytes > 0 {
			runtime.allocated_bytes += bytes
		}
		return
	}
	limit := runtime.policy.max_runtime_alloc_bytes
	remaining := limit - runtime.allocated_bytes
	if bytes > remaining {
		visible_remaining := if remaining > 0 { remaining } else { 0 }
		return error(resource_budget_message(label, bytes, visible_remaining,
			'remaining runtime bytes'))
	}
	runtime.allocated_bytes += bytes
}

fn (mut runtime Runtime) guard_process_memory_for_reservation(bytes int, label string) ! {
	if runtime.policy.max_process_memory_bytes == 0 {
		return
	}
	if runtime.process_memory_checked_at_ms == 0
		|| runtime.process_memory_reservation_guard_due(bytes) {
		runtime.guard_process_memory(label)!
		runtime.schedule_process_memory_reservation_guard(bytes)
	}
}

fn (runtime Runtime) process_memory_reservation_guard_due(bytes int) bool {
	if bytes <= 0 {
		return false
	}
	if runtime.process_memory_next_alloc_check_bytes <= 0 {
		return true
	}
	if runtime.allocated_bytes < runtime.process_memory_checked_alloc_bytes {
		return true
	}
	return runtime.allocated_bytes + bytes >= runtime.process_memory_next_alloc_check_bytes
}

fn (mut runtime Runtime) schedule_process_memory_reservation_guard(bytes int) {
	limit := runtime.policy.max_process_memory_bytes
	if limit == 0 {
		return
	}
	mut checked_bytes := runtime.allocated_bytes
	if bytes > 0 {
		checked_bytes += bytes
	}
	runtime.process_memory_checked_alloc_bytes = checked_bytes
	runtime.process_memory_next_alloc_check_bytes = checked_bytes +
		runtime_process_memory_reservation_sample_bytes_for(runtime.peak_process_memory_bytes, limit)
}

fn (mut runtime Runtime) guard_process_memory(label string) ! {
	limit := runtime.policy.max_process_memory_bytes
	if limit == 0 {
		return
	}
	now := time.now().unix_milli()
	if runtime.process_memory_checked_at_ms > 0
		&& now - runtime.process_memory_checked_at_ms < runtime_process_memory_sample_ms {
		runtime.schedule_process_memory_guard(runtime.peak_process_memory_bytes, limit)
		runtime.schedule_process_memory_reservation_guard(0)
		return
	}
	runtime.process_memory_checked_at_ms = now
	runtime.process_memory_checked_alloc_bytes = runtime.allocated_bytes
	used := host_runtime.used_memory() or { return }
	if runtime.process_memory_baseline_bytes == 0 {
		runtime.process_memory_baseline_bytes = used
	}
	mut growth := runtime.process_memory_growth(used)
	if runtime.should_collect_process_memory(growth, limit, now) {
		growth = runtime.collect_process_memory_growth(used)
	}
	if growth > runtime.peak_process_memory_bytes {
		runtime.peak_process_memory_bytes = growth
	}
	if growth > limit && gc_is_enabled() && runtime.process_memory_collected_at_ms != now {
		growth = runtime.collect_process_memory_growth(used)
	}
	runtime.schedule_process_memory_guard(growth, limit)
	runtime.schedule_process_memory_reservation_guard(0)
	if growth > limit {
		return error(process_memory_budget_message(label, growth, limit))
	}
}

fn runtime_process_memory_reservation_sample_bytes(limit u64) int {
	if limit == 0 {
		return runtime_process_memory_alloc_sample_min_bytes
	}
	scaled := limit * runtime_process_memory_alloc_sample_percent / 100
	if scaled == 0 {
		return 1
	}
	if scaled < u64(runtime_process_memory_alloc_sample_min_bytes) {
		return int(scaled)
	}
	if scaled > u64(runtime_process_memory_alloc_sample_max_bytes) {
		return runtime_process_memory_alloc_sample_max_bytes
	}
	return int(scaled)
}

fn (runtime Runtime) process_memory_growth(used u64) u64 {
	if used > runtime.process_memory_baseline_bytes {
		return used - runtime.process_memory_baseline_bytes
	}
	return 0
}

fn (runtime Runtime) should_collect_process_memory(growth u64, limit u64, now i64) bool {
	if limit == 0 || !gc_is_enabled() {
		return false
	}
	if !runtime_process_memory_decision(growth, limit).should_collect {
		return false
	}
	return runtime.process_memory_collected_at_ms == 0
		|| now - runtime.process_memory_collected_at_ms >= runtime_process_memory_collect_ms
}

fn (mut runtime Runtime) collect_process_memory_growth(before_used u64) u64 {
	runtime.compact_iterator_side_tables_for_memory_pressure()
	gc_collect()
	runtime.process_memory_gc_runs++
	runtime.process_memory_collected_at_ms = time.now().unix_milli()
	after_used := host_runtime.used_memory() or { before_used }
	if after_used < before_used {
		runtime.process_memory_reclaimed_bytes += before_used - after_used
	}
	return runtime.process_memory_growth(after_used)
}

fn (runtime Runtime) active_string_budget_limit() int {
	if runtime.policy.max_string_bytes > 0 {
		return runtime.policy.max_string_bytes
	}
	return runtime.policy.max_runtime_alloc_bytes
}

fn resource_budget_message(label string, requested int, limit int, unit string) string {
	return 'resource budget exceeded: ${label} would reserve ${resource_bytes_text(requested)} ${unit}; limit ${resource_bytes_text(limit)}. Redesign this Veloscript path to stream, chunk, cap, or reuse data instead of materializing an unbounded result.'
}

fn process_memory_budget_message(label string, used u64, limit u64) string {
	return 'process memory budget exceeded: ${label} grew by ${resource_u64_bytes_text(used)} private/committed memory; limit ${resource_u64_bytes_text(limit)}. Stop this Veloscript/Test262 path and redesign the hot loop to use O(1) reference math, streaming/chunking, or capped allocations before rerunning large suites.'
}

fn resource_bytes_text(bytes int) string {
	return resource_u64_bytes_text(u64(bytes))
}

fn resource_u64_bytes_text(bytes u64) string {
	if bytes >= 1073741824 {
		return '${bytes / 1073741824}GiB'
	}
	if bytes >= 1048576 {
		return '${bytes / 1048576}MiB'
	}
	if bytes >= 1024 {
		return '${bytes / 1024}KiB'
	}
	return '${bytes}B'
}
