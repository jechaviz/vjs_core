module vjs_core

fn ac_run(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/' }, RuntimePolicy{ max_source_bytes: 4096 })
}

fn ac_title(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_abort_controller() {
	r := ac_run("var c = new AbortController(); c.signal.addEventListener('abort', function(){}); c.abort(); document.title = '' + c.signal.aborted;")
	assert r.ok, r.error
	assert ac_title(r) == 'false', ac_title(r)
}
