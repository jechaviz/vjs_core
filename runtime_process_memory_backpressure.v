module veloscript_core

const runtime_process_memory_target_percent = u64(70)
const runtime_process_memory_warn_percent = u64(85)
const runtime_process_memory_normal_step_interval = 256
const runtime_process_memory_warm_step_interval = 64
const runtime_process_memory_pressure_step_interval = 16
const runtime_process_memory_critical_step_interval = 1

struct RuntimeProcessMemoryDecision {
	band           string
	step_interval  int
	should_collect bool
}

fn runtime_process_memory_decision(growth u64, limit u64) RuntimeProcessMemoryDecision {
	if limit == 0 || growth == 0 {
		return runtime_process_memory_normal_decision()
	}
	warn := runtime_process_memory_threshold(limit, runtime_process_memory_warn_percent)
	target := runtime_process_memory_threshold(limit, runtime_process_memory_target_percent)
	if growth >= limit {
		return RuntimeProcessMemoryDecision{
			band:           'critical'
			step_interval:  runtime_process_memory_critical_step_interval
			should_collect: true
		}
	}
	if growth >= warn {
		return RuntimeProcessMemoryDecision{
			band:           'pressure'
			step_interval:  runtime_process_memory_pressure_step_interval
			should_collect: true
		}
	}
	if growth >= target {
		return RuntimeProcessMemoryDecision{
			band:           'warm'
			step_interval:  runtime_process_memory_warm_step_interval
			should_collect: true
		}
	}
	return runtime_process_memory_normal_decision()
}

fn (mut runtime Runtime) schedule_process_memory_guard(growth u64, limit u64) {
	decision := runtime_process_memory_decision(growth, limit)
	runtime.process_memory_next_step = runtime.steps + decision.step_interval
}

fn runtime_process_memory_normal_decision() RuntimeProcessMemoryDecision {
	return RuntimeProcessMemoryDecision{
		band:           'normal'
		step_interval:  runtime_process_memory_normal_step_interval
		should_collect: false
	}
}

fn runtime_process_memory_threshold(limit u64, percent u64) u64 {
	if limit == 0 {
		return 0
	}
	scaled := limit * percent / 100
	if scaled == 0 {
		return 1
	}
	return scaled
}
