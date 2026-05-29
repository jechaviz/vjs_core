module veloscript_core

struct Test262AgentTimer {
	callback Value
	delay_ms int
}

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
		'setTimeout' {
			runtime.call_global_set_timeout_values(args)
		}
		'sleep', 'start', 'broadcast', 'receiveBroadcast', 'leaving', 'tryYield', 'trySleep' {
			undefined_value()
		}
		else {
			error('unsupported Test262.agent.${method}')
		}
	}
}

fn (mut runtime Runtime) test262_agent_get_report() Value {
	if runtime.test262_agent_reports.len == 0 {
		return null_value()
	}
	report := runtime.test262_agent_reports[0]
	runtime.test262_agent_reports = runtime.test262_agent_reports[1..].clone()
	return report
}

fn (mut runtime Runtime) test262_agent_report(args []Value) Value {
	runtime.test262_agent_reports << if args.len > 0 { args[0] } else { undefined_value() }
	return undefined_value()
}

fn (runtime Runtime) test262_agent_monotonic_now() Value {
	return number_value(f64(runtime.steps))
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
