module veloscript_core

import runtime as host_runtime
import time

const runtime_value_estimated_bytes = 64
const runtime_activation_estimated_bytes = 384
const runtime_process_memory_sample_ms = 100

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

fn (mut runtime Runtime) guard_function_activation(arg_count int, closure_count int, label string) ! {
	runtime.reserve_runtime_bytes(runtime_activation_estimated_bytes +
		(arg_count + closure_count) * runtime_value_estimated_bytes, label)!
}

fn (mut runtime Runtime) reserve_runtime_bytes(bytes int, label string) ! {
	runtime.guard_process_memory(label)!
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

fn (mut runtime Runtime) guard_process_memory(label string) ! {
	limit := runtime.policy.max_process_memory_bytes
	if limit == 0 {
		return
	}
	now := time.now().unix_milli()
	if runtime.process_memory_checked_at_ms > 0
		&& now - runtime.process_memory_checked_at_ms < runtime_process_memory_sample_ms {
		return
	}
	runtime.process_memory_checked_at_ms = now
	used := host_runtime.used_memory() or { return }
	if runtime.process_memory_baseline_bytes == 0 {
		runtime.process_memory_baseline_bytes = used
	}
	growth := if used > runtime.process_memory_baseline_bytes {
		used - runtime.process_memory_baseline_bytes
	} else {
		u64(0)
	}
	if growth > runtime.peak_process_memory_bytes {
		runtime.peak_process_memory_bytes = growth
	}
	if growth > limit {
		return error(process_memory_budget_message(label, growth, limit))
	}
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
