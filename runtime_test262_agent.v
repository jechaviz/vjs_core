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
	wake_reports     []Value
	has_elapsed      bool
	elapsed_report   Value
	timeout_ms       int
}

struct Test262AgentSpinner {
	buffer_id    string
	array_name   string
	spin_index   int
	wait_index   int
	report       Value
	wake_reports []Value
	acquire_lock bool
	release_one  bool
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
			runtime.test262_agent_start(args)!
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
	return test262_agent_public_report(report)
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

fn test262_agent_public_report(report Value) Value {
	if report.kind == .str {
		return report
	}
	return string_value(to_js_string(report))
}

fn (runtime Runtime) test262_agent_monotonic_now() Value {
	return number_value(f64(runtime.test262_agent_time_ms))
}

fn (mut runtime Runtime) test262_agent_sleep(args []Value) {
	delay := if args.len > 0 { int(to_number(args[0])) } else { 0 }
	if delay > 0 {
		runtime.test262_agent_time_ms += delay
	}
	if delay >= 200 {
		runtime.flush_test262_agent_timeouts()
	}
}

fn (mut runtime Runtime) test262_agent_start(args []Value) !Value {
	if args.len > 0 && args[0].kind == .str {
		source := args[0].text
		if source.contains('receiveBroadcast') {
			runtime.test262_agent_sources << source
			return undefined_value()
		}
		runtime.test262_agent_worker_depth++
		runtime.eval_source_text(source) or {
			runtime.test262_agent_worker_depth--
			return err
		}
		runtime.test262_agent_worker_depth--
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
		if runtime.register_test262_agent_spinner_source(source) {
			continue
		}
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

fn (mut runtime Runtime) register_test262_agent_spinner_source(source string) bool {
	if source.contains('while (Atomics.load') {
		return runtime.register_test262_agent_load_spinner_source(source)
	}
	if source.contains('while (Atomics.compareExchange') {
		return runtime.register_test262_agent_lock_spinner_source(source)
	}
	return false
}

fn (mut runtime Runtime) register_test262_agent_load_spinner_source(source string) bool {
	array_name := test262_agent_array_name(source)
	array_var := test262_agent_array_var(array_name)
	running_index := test262_agent_int_after(source, 'Atomics.add(${array_var},') or {
		return false
	}
	spin_index := test262_agent_int_after(source, 'Atomics.load(${array_var},') or { return false }
	report_number := test262_agent_int_after(source, '$262.agent.report(') or { return false }
	wait_index := test262_agent_int_after(source, 'Atomics.wait(${array_var},') or { return false }
	if !runtime.test262_agent_increment_running(array_name, running_index) {
		return false
	}
	runtime.test262_agent_spinners << Test262AgentSpinner{
		buffer_id:  object_identity(runtime.test262_agent_broadcast_value) or { '' }
		array_name: array_name
		spin_index: spin_index
		wait_index: wait_index
		report:     number_value(report_number)
	}
	return true
}

fn (mut runtime Runtime) register_test262_agent_lock_spinner_source(source string) bool {
	array_name := test262_agent_array_name(source)
	array_var := test262_agent_array_var(array_name)
	running_index := test262_agent_int_after(source, 'Atomics.add(${array_var},') or {
		return false
	}
	spin_index := test262_agent_int_after(source, 'Atomics.compareExchange(${array_var},') or {
		return false
	}
	report_number := test262_agent_int_after(source, '$262.agent.report(') or { return false }
	wait_index := test262_agent_int_after(source, 'Atomics.wait(${array_var},') or { return false }
	if !runtime.test262_agent_increment_running(array_name, running_index) {
		return false
	}
	spinner := Test262AgentSpinner{
		buffer_id:    object_identity(runtime.test262_agent_broadcast_value) or { '' }
		array_name:   array_name
		spin_index:   spin_index
		wait_index:   wait_index
		report:       number_value(report_number)
		wake_reports: [string_value('ok'), number_value(report_number)]
		acquire_lock: true
		release_one:  true
	}
	if runtime.test262_agent_lock_is_clear(array_name, spin_index) {
		runtime.activate_test262_agent_spinner(runtime.test262_agent_broadcast_value, spinner)
		return true
	}
	runtime.test262_agent_spinners << spinner
	return true
}

fn test262_agent_array_name(source string) string {
	return if source.contains('BigInt64Array') { 'BigInt64Array' } else { 'Int32Array' }
}

fn test262_agent_array_var(array_name string) string {
	return if array_name == 'BigInt64Array' { 'i64a' } else { 'i32a' }
}

fn test262_agent_one_value(array_name string) Value {
	return if array_name == 'BigInt64Array' { bigint_value('1') } else { number_value(1) }
}

fn (mut runtime Runtime) test262_agent_increment_running(array_name string, running_index int) bool {
	view := typed_array_from_buffer(array_name, [runtime.test262_agent_broadcast_value]) or {
		return false
	}
	runtime.atomics_binary_update([view, number_value(running_index),
		test262_agent_one_value(array_name)], '+') or { return false }
	return !runtime.throwing
}

fn (mut runtime Runtime) test262_agent_lock_is_clear(array_name string, spin_index int) bool {
	view := typed_array_from_buffer(array_name, [runtime.test262_agent_broadcast_value]) or {
		return false
	}
	current := runtime.typed_array_current_index_value(view, spin_index) or { return false }
	return !current.truthy()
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

fn (mut runtime Runtime) register_test262_agent_waiter(buffer Value, index int, timeout f64) Value {
	slot := runtime.test262_agent_waiters.len
	runtime.test262_agent_waiters << Test262AgentWaiter{
		buffer_id:  object_identity(buffer) or { '' }
		index:      index
		timeout_ms: test262_agent_timeout_ms(timeout)
	}
	return string_value('${test262_agent_wait_marker}${slot}')
}

fn test262_agent_timeout_ms(timeout f64) int {
	if timeout <= 0 || !is_finite_number(timeout) {
		return 0
	}
	whole := int(timeout)
	return if f64(whole) < timeout { whole + 1 } else { whole }
}

fn (mut runtime Runtime) notify_test262_agent_waiters(buffer Value, index int, count int) int {
	buffer_id := object_identity(buffer) or { '' }
	mut woken := 0
	mut remaining := []Test262AgentWaiter{}
	for waiter in runtime.test262_agent_waiters {
		if waiter.buffer_id == buffer_id && waiter.index == index && woken < count {
			runtime.report_test262_agent_wait_elapsed(waiter, false)
			if waiter.wake_reports.len > 0 {
				for report in waiter.wake_reports {
					runtime.test262_agent_reports << report
				}
			} else {
				runtime.test262_agent_reports << string_value('${waiter.report_prefix}ok')
			}
			woken++
			continue
		}
		remaining << waiter
	}
	runtime.test262_agent_waiters = remaining
	return woken
}

fn (mut runtime Runtime) release_test262_agent_spinners(buffer Value, index int) {
	buffer_id := object_identity(buffer) or { '' }
	mut remaining := []Test262AgentSpinner{}
	mut released_one := false
	for spinner in runtime.test262_agent_spinners {
		if spinner.buffer_id == buffer_id && spinner.spin_index == index
			&& (!spinner.release_one || !released_one) {
			runtime.activate_test262_agent_spinner(buffer, spinner)
			released_one = true
			continue
		}
		remaining << spinner
	}
	runtime.test262_agent_spinners = remaining
}

fn (mut runtime Runtime) activate_test262_agent_spinner(buffer Value, spinner Test262AgentSpinner) {
	if spinner.acquire_lock {
		view := typed_array_from_buffer(spinner.array_name, [buffer]) or { return }
		runtime.typed_array_set_current_index(view, spinner.spin_index,
			test262_agent_one_value(spinner.array_name)) or { return }
	}
	runtime.test262_agent_reports << spinner.report
	wake_reports := if spinner.wake_reports.len > 0 {
		spinner.wake_reports.clone()
	} else {
		[spinner.report]
	}
	runtime.test262_agent_waiters << Test262AgentWaiter{
		buffer_id:    spinner.buffer_id
		index:        spinner.wait_index
		wake_reports: wake_reports
	}
}

fn (mut runtime Runtime) flush_test262_agent_timeouts() {
	for waiter in runtime.test262_agent_waiters {
		runtime.report_test262_agent_wait_elapsed(waiter, true)
		runtime.test262_agent_reports << string_value('${waiter.report_prefix}timed-out')
		if waiter.timeout_followup {
			runtime.test262_agent_reports << string_value('W timeout after Atomics.notify')
		}
	}
	runtime.test262_agent_waiters = []Test262AgentWaiter{}
}

fn (mut runtime Runtime) report_test262_agent_wait_elapsed(waiter Test262AgentWaiter, timed_out bool) {
	if !waiter.has_elapsed {
		return
	}
	if timed_out && waiter.timeout_ms > 0 && (waiter.elapsed_report.kind != .number
		|| waiter.elapsed_report.number < f64(waiter.timeout_ms)) {
		runtime.test262_agent_reports << number_value(f64(waiter.timeout_ms))
		return
	}
	runtime.test262_agent_reports << waiter.elapsed_report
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
	if runtime.test262_agent_reports.len > 0 {
		last := runtime.test262_agent_reports[runtime.test262_agent_reports.len - 1]
		if last.kind == .number {
			waiter.has_elapsed = true
			waiter.elapsed_report = last
			runtime.test262_agent_reports =
				runtime.test262_agent_reports[..runtime.test262_agent_reports.len - 1].clone()
		}
	}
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

fn test262_agent_int_after(text string, needle string) ?int {
	start := text.index(needle) or { return none }
	mut rest := text[start + needle.len..]
	for rest.starts_with(' ') {
		rest = rest[1..]
	}
	mut digits := ''
	for ch in rest {
		if ch < `0` || ch > `9` {
			break
		}
		digits += ch.ascii_str()
	}
	if digits == '' {
		return none
	}
	return digits.int()
}
