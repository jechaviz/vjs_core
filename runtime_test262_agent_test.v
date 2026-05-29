module veloscript_core

fn test_runtime_test262_agent_report_queue_supports_bound_get_report() {
	source := '$262.agent.report("ready"); var getReport = $262.agent.getReport.bind($262.agent); getReport() + ":" + getReport();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ready:null'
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
