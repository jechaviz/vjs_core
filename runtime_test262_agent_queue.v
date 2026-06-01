module veloscript_core

const test262_agent_queue_compact_min_head = 32

fn (runtime Runtime) test262_agent_pending_report_count() int {
	if runtime.test262_agent_report_head >= runtime.test262_agent_reports.len {
		return 0
	}
	return runtime.test262_agent_reports.len - runtime.test262_agent_report_head
}

fn (runtime Runtime) test262_agent_has_pending_reports() bool {
	return runtime.test262_agent_pending_report_count() > 0
}

fn (mut runtime Runtime) test262_agent_push_report(report Value) {
	runtime.test262_agent_reports << report
}

fn (mut runtime Runtime) test262_agent_pop_report() ?Value {
	if !runtime.test262_agent_has_pending_reports() {
		return none
	}
	report := runtime.test262_agent_reports[runtime.test262_agent_report_head]
	runtime.test262_agent_report_head++
	runtime.compact_test262_agent_reports_if_needed()
	return report
}

fn (runtime Runtime) test262_agent_last_pending_report() ?Value {
	if !runtime.test262_agent_has_pending_reports() {
		return none
	}
	return runtime.test262_agent_reports[runtime.test262_agent_reports.len - 1]
}

fn (mut runtime Runtime) test262_agent_pop_last_pending_report() ?Value {
	if !runtime.test262_agent_has_pending_reports() {
		return none
	}
	last := runtime.test262_agent_reports[runtime.test262_agent_reports.len - 1]
	runtime.test262_agent_reports.trim(runtime.test262_agent_reports.len - 1)
	if runtime.test262_agent_report_head > runtime.test262_agent_reports.len {
		runtime.test262_agent_report_head = runtime.test262_agent_reports.len
	}
	runtime.compact_test262_agent_reports_if_needed()
	return last
}

fn (mut runtime Runtime) compact_test262_agent_reports_if_needed() {
	if runtime.test262_agent_report_head == 0 {
		return
	}
	if runtime.test262_agent_report_head >= runtime.test262_agent_reports.len {
		runtime.test262_agent_reports.clear()
		runtime.test262_agent_report_head = 0
		return
	}
	if runtime.test262_agent_report_head >= test262_agent_queue_compact_min_head
		&& runtime.test262_agent_report_head * 2 >= runtime.test262_agent_reports.len {
		runtime.test262_agent_reports =
			runtime.test262_agent_reports[runtime.test262_agent_report_head..].clone()
		runtime.test262_agent_report_head = 0
	}
}

fn (runtime Runtime) test262_agent_pending_timer_count() int {
	if runtime.test262_agent_timer_head >= runtime.test262_agent_timers.len {
		return 0
	}
	return runtime.test262_agent_timers.len - runtime.test262_agent_timer_head
}

fn (mut runtime Runtime) test262_agent_push_timer(timer Test262AgentTimer) int {
	runtime.test262_agent_timers << timer
	return runtime.test262_agent_pending_timer_count()
}

fn (mut runtime Runtime) test262_agent_pop_timer() ?Test262AgentTimer {
	if runtime.test262_agent_pending_timer_count() == 0 {
		return none
	}
	timer := runtime.test262_agent_timers[runtime.test262_agent_timer_head]
	runtime.test262_agent_timer_head++
	runtime.compact_test262_agent_timers_if_needed()
	return timer
}

fn (mut runtime Runtime) compact_test262_agent_timers_if_needed() {
	if runtime.test262_agent_timer_head == 0 {
		return
	}
	if runtime.test262_agent_timer_head >= runtime.test262_agent_timers.len {
		runtime.test262_agent_timers.clear()
		runtime.test262_agent_timer_head = 0
		return
	}
	if runtime.test262_agent_timer_head >= test262_agent_queue_compact_min_head
		&& runtime.test262_agent_timer_head * 2 >= runtime.test262_agent_timers.len {
		runtime.test262_agent_timers =
			runtime.test262_agent_timers[runtime.test262_agent_timer_head..].clone()
		runtime.test262_agent_timer_head = 0
	}
}
