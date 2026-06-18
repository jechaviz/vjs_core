module vjs_core

fn run_src(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/' },
		RuntimePolicy{ max_source_bytes: 4096 })
}

fn title_of(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_mutation_observer_noop() {
	r := run_src('var o = new MutationObserver(function(){}); o.observe(document, { childList: true }); var recs = o.takeRecords(); o.disconnect(); document.title = "" + recs.length;')
	assert r.ok, r.error
	assert title_of(r) == '0', title_of(r)
}

fn test_other_observers_construct() {
	r := run_src('var a = new IntersectionObserver(function(){}); a.observe(document); var b = new ResizeObserver(function(){}); b.observe(document); document.title = "ok";')
	assert r.ok, r.error
	assert title_of(r) == 'ok', title_of(r)
}
