module veloscript_core

fn test_runtime_test262_agent_report_queue_supports_bound_get_report() {
	source := '$262.agent.start(`$262.agent.report(42);`); var getReport = $262.agent.getReport.bind($262.agent); getReport() + ":" + getReport();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:null'
}

fn test_runtime_test262_agent_report_queue_compacts_consumed_head() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or {
		assert false, err.msg()
		return
	}
	for index in 0 .. 96 {
		runtime.test262_agent_push_report(number_value(index))
	}
	for index in 0 .. 80 {
		report := runtime.test262_agent_get_report()
		assert report.display() == '${index}'
	}
	assert runtime.test262_agent_pending_report_count() == 16
	assert runtime.test262_agent_report_head < test262_agent_queue_compact_min_head
}

fn test_runtime_test262_agent_surface_exposes_global_timer_and_timeouts() {
	source := 'typeof $262.agent.monotonicNow + ":" + ($262.agent.monotonicNow() <= $262.agent.monotonicNow()) + ":" + $262.agent.timeouts.small + ":" + (this.setTimeout === setTimeout);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:true:200:true'
}

fn test_runtime_test262_agent_timer_drains_before_async_done_check() {
	source := 'globalThis.__veloscript_test262_done = false; function $DONE(error) { if (error) { throw error; } globalThis.__veloscript_test262_done = true; } var outcome = null; function wait() { if (outcome === "timed-out") { $DONE(); return; } $262.agent.setTimeout(wait, 0); } wait(); Promise.resolve("timed-out").then(result => { outcome = result; }); globalThis.__veloscript_test262_done === true;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 4096
		max_steps:        4096
	})
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_test262_agent_wait_async_promise_all_reaches_done() {
	source := [
		r'globalThis.__veloscript_test262_done = false;',
		r'globalThis.$DONE = function $DONE(error) { if (error) { throw error; } globalThis.__veloscript_test262_done = true; };',
		r'var $DONE = globalThis.$DONE;',
		r'const i64a = new BigInt64Array(new SharedArrayBuffer(BigInt64Array.BYTES_PER_ELEMENT * 4));',
		r'const valueOf = { valueOf() { return true; } };',
		r'const toPrimitive = { [Symbol.toPrimitive]() { return true; } };',
		r'let outcomes = [];',
		r'(function wait() {',
		r'  if (outcomes.length) {',
		r'    if (outcomes[0] !== "timed-out" || outcomes[1] !== "timed-out" || outcomes[2] !== "timed-out") {',
		r'      throw new Error("unexpected outcomes");',
		r'    }',
		r'    $DONE();',
		r'    return;',
		r'  }',
		r'  $262.agent.setTimeout(wait, 0);',
		r'})();',
		r'Promise.all([',
		r'  Atomics.waitAsync(i64a, 0, 0n, true).value,',
		r'  Atomics.waitAsync(i64a, 0, 0n, valueOf).value,',
		r'  Atomics.waitAsync(i64a, 0, 0n, toPrimitive).value',
		r']).then(results => outcomes = results, $DONE);',
		r'globalThis.__veloscript_test262_done === true;',
	].join('\n')
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        8192
	})
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_test262_agent_broadcast_notifies_deferred_waiter() {
	source := '$262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i32a = new Int32Array(sab); Atomics.add(i32a, 1, 1); $262.agent.report("A " + Atomics.wait(i32a, 0, 0)); $262.agent.leaving(); });`); var i32a = new Int32Array(new SharedArrayBuffer(8)); $262.agent.broadcast(i32a.buffer); Atomics.load(i32a, 1) + ":" + Atomics.notify(i32a, 0) + ":" + $262.agent.getReport();'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 4096
		max_steps:        4096
	})
	assert result.ok, result.error
	assert result.value.display() == '1:1:A ok'
}

fn test_runtime_test262_agent_sleep_times_out_deferred_waiter() {
	source := '$262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i32a = new Int32Array(sab); Atomics.add(i32a, 1, 1); $262.agent.report(Atomics.wait(i32a, 0, 0, 100)); $262.agent.leaving(); });`); var i32a = new Int32Array(new SharedArrayBuffer(8)); $262.agent.broadcast(i32a.buffer); $262.agent.trySleep(100); Atomics.load(i32a, 1) + ":" + $262.agent.getReport();'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 4096
		max_steps:        4096
	})
	assert result.ok, result.error
	assert result.value.display() == '1:timed-out'
}

fn test_runtime_test262_agent_broadcast_notifies_bigint_waiters() {
	source := '$262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i64a = new BigInt64Array(sab); Atomics.add(i64a, 2, 1n); $262.agent.report("A " + Atomics.wait(i64a, 0, 0n)); $262.agent.leaving(); });`); var i64a = new BigInt64Array(new SharedArrayBuffer(32)); $262.agent.broadcast(i64a.buffer); Atomics.load(i64a, 2) + ":" + Atomics.notify(i64a, 0) + ":" + $262.agent.getReport();'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 4096
		max_steps:        4096
	})
	assert result.ok, result.error
	assert result.value.display() == '1:1:A ok'
}

fn test_runtime_test262_agent_safe_broadcast_notifies_bigint_waiters() {
	source := 'function safeBroadcast(typedArray) { let Constructor = Object.getPrototypeOf(typedArray).constructor; let temp = new Constructor(new SharedArrayBuffer(Constructor.BYTES_PER_ELEMENT)); Atomics.wait(temp, 0, BigInt(1)); $262.agent.broadcast(typedArray.buffer); } $262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i64a = new BigInt64Array(sab); Atomics.add(i64a, 2, 1n); $262.agent.report("A " + Atomics.wait(i64a, 0, 0n)); $262.agent.leaving(); });`); var i64a = new BigInt64Array(new SharedArrayBuffer(32)); safeBroadcast(i64a); Atomics.load(i64a, 2) + ":" + Atomics.notify(i64a, 0) + ":" + $262.agent.getReport();'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        4096
	})
	assert result.ok, result.error
	assert result.value.display() == '1:1:A ok'
}

fn test_runtime_test262_agent_notify_all_on_location_shape() {
	source := r'function safeBroadcast(typedArray) { let Constructor = Object.getPrototypeOf(typedArray).constructor; let temp = new Constructor(new SharedArrayBuffer(Constructor.BYTES_PER_ELEMENT)); Atomics.wait(temp, 0, BigInt(1)); $262.agent.broadcast(typedArray.buffer); } const WAIT_INDEX = 0; const WAIT_FAKE = 1; const RUNNING = 2; const NOTIFY_INDEX = 3; const NUMAGENT = 3; const TIMEOUT = 1000; const i64a = new BigInt64Array(new SharedArrayBuffer(BigInt64Array.BYTES_PER_ELEMENT * 4)); for (var i = 0; i < NUMAGENT; i++) { $262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i64a = new BigInt64Array(sab); Atomics.add(i64a, ${RUNNING}, 1n); $262.agent.report("A " + Atomics.wait(i64a, ${WAIT_INDEX}, 0n)); $262.agent.leaving(); });`); } $262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i64a = new BigInt64Array(sab); Atomics.add(i64a, ${RUNNING}, 1n); $262.agent.report("B " + Atomics.wait(i64a, ${WAIT_FAKE}, 0n, ${TIMEOUT})); const result = Atomics.load(i64a, ${NOTIFY_INDEX}) === 1n ? "timeout after Atomics.notify" : "timeout before Atomics.notify"; $262.agent.report("W " + result); $262.agent.leaving(); });`); safeBroadcast(i64a); var running = Atomics.load(i64a, RUNNING); var notified = Atomics.notify(i64a, WAIT_INDEX); Atomics.store(i64a, NOTIFY_INDEX, 1n); $262.agent.trySleep(TIMEOUT); var reports = []; for (var j = 0; j < 5; j++) reports.push($262.agent.getReport()); reports.sort(); running + ":" + notified + ":" + reports.join("|");'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 12000
		max_steps:        20000
	})
	assert result.ok, result.error
	assert result.value.display() == '4:3:A ok|A ok|A ok|B timed-out|W timeout after Atomics.notify'
}

fn test_runtime_test262_agent_wait_timeout_advances_monotonic_clock() {
	source := r'$262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i32a = new Int32Array(sab); const before = $262.agent.monotonicNow(); const result = Atomics.wait(i32a, 0, 0, 200); $262.agent.report($262.agent.monotonicNow() - before); $262.agent.report(result); $262.agent.leaving(); });`); const i32a = new Int32Array(new SharedArrayBuffer(16)); $262.agent.broadcast(i32a.buffer); $262.agent.getReport() + ":" + $262.agent.getReport();'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        20000
	})
	assert result.ok, result.error
	assert result.value.display() == '200:timed-out'
}

fn test_runtime_test262_agent_releases_spinners_in_store_order() {
	source := r'const NUMAGENT = 3; const WAIT_INDEX = 0; const SPIN = 1; const RUNNING = SPIN + NUMAGENT; const BUFFER_SIZE = RUNNING + 1; for (var i = 0; i < NUMAGENT; i++) { $262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i32a = new Int32Array(sab); Atomics.add(i32a, ${RUNNING}, 1); while (Atomics.load(i32a, ${SPIN + i}) === 0) {} $262.agent.report(${i}); Atomics.wait(i32a, ${WAIT_INDEX}, 0); $262.agent.report(${i}); $262.agent.leaving(); });`); } const i32a = new Int32Array(new SharedArrayBuffer(Int32Array.BYTES_PER_ELEMENT * BUFFER_SIZE)); $262.agent.broadcast(i32a.buffer); var waiterlist = []; for (var i = 0; i < NUMAGENT; i++) { Atomics.store(i32a, SPIN + i, 1); waiterlist.push($262.agent.getReport()); } var notified = []; for (var i = 0; i < NUMAGENT; i++) { Atomics.notify(i32a, WAIT_INDEX, 1); notified.push($262.agent.getReport()); } waiterlist.join("") + ":" + notified.join("");'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        20000
	})
	assert result.ok, result.error
	assert result.value.display() == '012:012'
}

fn test_runtime_test262_agent_lock_spinners_emit_status_fifo() {
	source := r'const NUMAGENT = 3; const WAIT_INDEX = 0; const RUNNING = 1; const LOCK_INDEX = 2; for (var i = 0; i < NUMAGENT; i++) { var agentNum = i; $262.agent.start(`$262.agent.receiveBroadcast(function(sab) { const i32a = new Int32Array(sab); Atomics.add(i32a, ${RUNNING}, 1); while (Atomics.compareExchange(i32a, ${LOCK_INDEX}, 0, 1) !== 0) ; $262.agent.report(${agentNum}); var status = Atomics.wait(i32a, ${WAIT_INDEX}, 0); $262.agent.report(status); $262.agent.report(${agentNum}); $262.agent.leaving(); });`); } const i32a = new Int32Array(new SharedArrayBuffer(Int32Array.BYTES_PER_ELEMENT * 4)); $262.agent.broadcast(i32a.buffer); const started = []; for (var i = 0; i < NUMAGENT; i++) { started.push($262.agent.getReport()); Atomics.store(i32a, LOCK_INDEX, 0); } const notified = []; for (var i = 0; i < NUMAGENT; i++) { Atomics.notify(i32a, WAIT_INDEX, 1); notified.push($262.agent.getReport()); notified.push($262.agent.getReport()); } started.join("") + ":" + notified.join("");'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 12000
		max_steps:        30000
	})
	assert result.ok, result.error
	assert result.value.display() == '012:ok0ok1ok2'
}
