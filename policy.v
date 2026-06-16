module veloscript_core

pub struct RuntimePolicy {
pub:
	max_source_bytes             int = 8192
	max_steps                    int = 4096
	max_runtime_ms               int
	max_string_bytes             int  = 8388608
	max_array_items              int  = 1000000
	max_runtime_alloc_bytes      int  = 134217728
	max_process_memory_bytes     u64  = 536870912
	max_dom_nodes                int  = 512
	allow_timers                 bool = true
	allow_events                 bool = true
	allow_network                bool
	test262_harness_accelerators bool
	atomics_can_block            bool = true
}

pub fn strict_policy() RuntimePolicy {
	return RuntimePolicy{}
}

pub fn test262_policy() RuntimePolicy {
	return RuntimePolicy{
		max_source_bytes:             8192
		max_steps:                    5000000
		test262_harness_accelerators: true
	}
}

pub fn tiny_policy() RuntimePolicy {
	return RuntimePolicy{
		max_source_bytes:         2048
		max_steps:                512
		max_string_bytes:         32768
		max_array_items:          4096
		max_runtime_alloc_bytes:  262144
		max_process_memory_bytes: 16777216
		max_dom_nodes:            128
		allow_timers:             false
		allow_events:             false
	}
}

pub fn (policy RuntimePolicy) validate_source(source string) ! {
	if source.len > policy.max_source_bytes {
		return error('source exceeds policy max_source_bytes=${policy.max_source_bytes}')
	}
}
