module vjs_core

fn ev_run(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/' }, RuntimePolicy{ max_source_bytes: 4096 })
}

fn ev_title(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_event_construct() {
	r := ev_run("var ev = new Event('click'); ev.preventDefault(); document.title = ev.type;")
	assert r.ok, r.error
	assert ev_title(r) == 'click', ev_title(r)
}

fn test_custom_event_detail() {
	r := ev_run("var ev = new CustomEvent('ping', { detail: 'data42' }); ev.stopPropagation(); document.title = ev.detail;")
	assert r.ok, r.error
	assert ev_title(r) == 'data42', ev_title(r)
}
