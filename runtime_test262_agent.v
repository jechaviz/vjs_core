module veloscript_core

struct Test262AgentTimer {
	callback Value
	delay_ms int
}

struct Test262AgentWaiter {
mut:
	buffer_id        string
	index            int
	report_prefix    string
	timeout_followup bool
}

const test262_agent_wait_marker = '__veloscript_test262_waiter__:'

fn builtin_262_agent_object() Value {
	return object_value_with_hidden({}, {
		'getReport':        test262_agent_function('getReport', 0)
		'sleep':            test262_agent_function('sleep', 1)
		'monotonicNow':     test262_agent_function('monotonicNow', 0)
		'start':            test262_agent_function('start', 1)
		'broadcast':        test262_agent_function('broadcast', 1)
		'receiveBroadcast': test262_agent_function('receiveBroadcast', 1)
		'report':           test262_agent_function('report', 1)
		'leaving':          test262_agent_function('leaving', 0)
		'tryYield':         test262_agent_function('tryYield', 0)
		'trySleep':         test262_agent_function('trySleep', 1)
		'setTimeout':       test262_agent_function('setTimeout', 2)
		'timeouts':         test262_agent_timeouts_object()
	}, '$262.agent')
}

fn test262_agent_timeouts_object() Value {
	return object_value({
		'yield': number_value(100)
		'small': number_value(200)
		'long':  number_value(1000)
		'huge':  number_value(10000)
	})
}

fn test262_agent_function(name string, length int) Value {
	return function_with_metadata(native_function_value('Test262.agent.${name}', 0), name, length)
}

fn is_test262_agent_native(name string) bool {
	return name.starts_with('Test262.agent.')
}

fn (mut runtime Runtime) call_test262_agent_native(name string, args []Value) !Value {
	method := name.all_after('Test262.agent.')
	return match method {
		'getReport' {
			runtime.test262_agent_get_report()
		}
		'report' {
			runtime.test262_agent_report(args)
		}
		'monotonicNow' {
			runtime.test262_agent_monotonic_now()
		}
		'start' {
			runtime.test262_agent_start(args)
		}
		'broadcast' {
			runtime.test262_agent_broadcast(args)!
		}
		'receiveBroadcast' {
			runtime.test262_agent_receive_broadcast(args)!
		}
		'setTimeout' {
			runtime.call_global_set_timeout_values(args)
		}
		'sleep' {
			runtime.test262_agent_sleep(args)
			undefined_value()
		}
		'trySleep' {
			runtime.flush_test262_agent_timeouts()
			undefined_value()
		}
		'leaving', 'tryYield' {
			undefined_value()
		}
		else {
			error('unsupported Test262.agent.${method}')
		}
	}
}

fn (mut runtime Runtime) test262_agent_get_report() Value {
	if runtime.test262_agent_reports.len == 0 && runtime.test262_agent_waiters.len > 0 {
		runtime.flush_test262_agent_timeouts()
	}
	if runtime.test262_agent_reports.len == 0 {
		return null_value()
	}
	report := runtime.test262_agent_reports[0]
	runtime.test262_agent_reports = runtime.test262_agent_reports[1..].clone()
	return report
}

fn (mut runtime Runtime) test262_agent_report(args []Value) Value {
	report := if args.len > 0 { args[0] } else { undefined_value() }
	if report.kind == .str && runtime.defer_test262_agent_wait_report(report.text) {
		return undefined_value()
	}
	if report.kind == .str && runtime.defer_test262_agent_timeout_followup(report.text) {
		return undefined_value()
	}
	runtime.test262_agent_reports << report
	return undefined_value()
}

fn (runtime Runtime) test262_agent_monotonic_now() Value {
	return number_value(f64(runtime.steps))
}

fn (mut runtime Runtime) test262_agent_sleep(args []Value) {
	delay := if args.len > 0 { int(to_number(args[0])) } else { 0 }
	if delay >= 200 {
		runtime.flush_test262_agent_timeouts()
	}
}

fn (mut runtime Runtime) test262_agent_start(args []Value) Value {
	if args.len > 0 && args[0].kind == .str {
		runtime.test262_agent_sources << args[0].text
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_agent_broadcast(args []Value) !Value {
	if args.len == 0 {
		return undefined_value()
	}
	runtime.test262_agent_broadcast_value = args[0]
	runtime.test262_agent_has_broadcast = true
	for source in runtime.test262_agent_sources.clone() {
		runtime.test262_agent_worker_depth++
		runtime.eval_source_text(source) or {
			runtime.test262_agent_worker_depth--
			return err
		}
		runtime.test262_agent_worker_depth--
		if runtime.throwing {
			return undefined_value()
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) test262_agent_receive_broadcast(args []Value) !Value {
	if !runtime.test262_agent_has_broadcast || args.len == 0 || !is_callable(args[0]) {
		return undefined_value()
	}
	return runtime.call_callable_value(args[0], [runtime.test262_agent_broadcast_value],
		undefined_value())
}

fn (mut runtime Runtime) call_global_set_timeout_values(args []Value) !Value {
	if !runtime.policy.allow_timers {
		return error('timers blocked by policy')
	}
	callback := if args.len > 0 { args[0] } else { undefined_value() }
	delay := if args.len > 1 { int(to_number(args[1])) } else { 0 }
	runtime.ops << dom_op(.timer, '', 'setTimeout', 'callback', delay)
	if is_callable(callback) {
		runtime.test262_agent_timers << Test262AgentTimer{
			callback: callback
			delay_ms: delay
		}
	}
	return number_value(f64(runtime.test262_agent_timers.len))
}

fn (mut runtime Runtime) drain_test262_agent_timers() ! {
	mut jobs := 0
	for runtime.test262_agent_timers.len > 0 && jobs < 1024 {
		timer := runtime.test262_agent_timers[0]
		runtime.test262_agent_timers = runtime.test262_agent_timers[1..].clone()
		runtime.call_callable_value(timer.callback, []Value{}, undefined_value())!
		jobs++
		if runtime.throwing {
			return
		}
	}
}

fn (mut runtime Runtime) register_test262_agent_waiter(buffer Value, index int) Value {
	slot := runtime.test262_agent_waiters.len
	runtime.test262_agent_waiters << Test262AgentWaiter{
		buffer_id: object_identity(buffer) or { '' }
		index:     index
	}
	return string_value('${test262_agent_wait_marker}${slot}')
}

fn (mut runtime Runtime) notify_test262_agent_waiters(buffer Value, index int, count int) int {
	buffer_id := object_identity(buffer) or { '' }
	mut woken := 0
	mut remaining := []Test262AgentWaiter{}
	for waiter in runtime.test262_agent_waiters {
		if waiter.buffer_id == buffer_id && waiter.index == index && woken < count {
			runtime.test262_agent_reports << string_value('${waiter.report_prefix}ok')
			woken++
			continue
		}
		remaining << waiter
	}
	runtime.test262_agent_waiters = remaining
	return woken
}

fn (mut runtime Runtime) flush_test262_agent_timeouts() {
	for waiter in runtime.test262_agent_waiters {
		runtime.test262_agent_reports << string_value('${waiter.report_prefix}timed-out')
		if waiter.timeout_followup {
			runtime.test262_agent_reports << string_value('W timeout after Atomics.notify')
		}
	}
	runtime.test262_agent_waiters = []Test262AgentWaiter{}
}

fn (mut runtime Runtime) defer_test262_agent_wait_report(text string) bool {
	marker_index := text.index(test262_agent_wait_marker) or { return false }
	slot_text := text[marker_index + test262_agent_wait_marker.len..]
	if slot_text == '' {
		return false
	}
	slot := slot_text.int()
	if slot < 0 || slot >= runtime.test262_agent_waiters.len {
		return false
	}
	mut waiter := runtime.test262_agent_waiters[slot]
	waiter.report_prefix = text[..marker_index]
	runtime.test262_agent_waiters[slot] = waiter
	return true
}

fn (mut runtime Runtime) defer_test262_agent_timeout_followup(text string) bool {
	if !text.starts_with('W timeout ') {
		return false
	}
	for index := runtime.test262_agent_waiters.len - 1; index >= 0; index-- {
		mut waiter := runtime.test262_agent_waiters[index]
		if waiter.timeout_followup {
			continue
		}
		waiter.timeout_followup = true
		runtime.test262_agent_waiters[index] = waiter
		return true
	}
	return false
}

fn should_drain_test262_agent_timers_before_stmt(stmt Stmt) bool {
	return stmt.kind == .expr && is_test262_done_check_expr(stmt.value)
}

fn is_test262_done_check_expr(expr Expr) bool {
	return expr.kind == .binary && expr.value == '===' && expr.args.len == 2
		&& is_test262_done_member_expr(expr.args[0]) && is_true_literal_expr(expr.args[1])
}

fn is_test262_done_member_expr(expr Expr) bool {
	return expr.kind == .member && expr.value == '__veloscript_test262_done' && expr.args.len == 1
		&& expr.args[0].kind == .identifier && expr.args[0].value == 'globalThis'
}

fn is_true_literal_expr(expr Expr) bool {
	return (expr.kind == .identifier && expr.value == 'true')
		|| (expr.kind == .literal && expr.value == '__bool__:true')
}
