module vjs_core

fn mm_title(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_window_matchmedia() {
	r := eval(EvalRequest{
		source: "var m = window.matchMedia('(max-width: 600px)'); m.addEventListener('change', function(){}); document.title = m.media + '|' + m.matches;"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	assert mm_title(r) == '(max-width: 600px)|false', mm_title(r)
}

fn test_bare_matchmedia() {
	r := eval(EvalRequest{
		source: "var m = matchMedia('(min-width: 0px)'); document.title = '' + m.matches;"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	assert mm_title(r) == 'false', mm_title(r)
}
