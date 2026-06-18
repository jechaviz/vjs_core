module vjs_core

// Proves the raised max_steps budget runs loops far past the old 4096-step cap.
// Loop kept modest so it also completes under -gc none (no GC) without tripping
// the process-memory guard; with GC (shell -gc boehm) it scales much higher.
fn test_step_budget_raised() {
	pol := RuntimePolicy{
		max_source_bytes: 4096
		max_steps:        2_000_000
	}
	r := eval(EvalRequest{
		source: 'var n = 0; for (var i = 0; i < 800; i++) { n = n + 1; } document.title = "" + n;'
		url:    'https://e/'
	}, pol)
	assert r.ok, r.error
	mut title := ''
	for op in r.ops {
		if op.kind == .set_title {
			title = op.value
		}
	}
	assert title == '800', 'title=${title}'
}
