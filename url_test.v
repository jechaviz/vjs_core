module vjs_core

fn title_of_url(r RunResult) string {
	for op in r.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_url_parse() {
	r := eval(EvalRequest{
		source: "var u = new URL('https://ex.com:8080/a/b?x=1&y=2#frag'); document.title = u.protocol + '|' + u.hostname + '|' + u.port + '|' + u.pathname + '|' + u.search + '|' + u.hash + '|' + u.origin;"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 8192 })
	assert r.ok, r.error
	assert title_of_url(r) == 'https:|ex.com|8080|/a/b|?x=1&y=2|#frag|https://ex.com:8080', title_of_url(r)
}

fn test_search_params() {
	r := eval(EvalRequest{
		source: "var p = new URLSearchParams('a=1&b=2&a=3'); document.title = p.get('a') + '|' + p.getAll('a').length + '|' + p.has('b') + '|' + p.has('z');"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 8192 })
	assert r.ok, r.error
	assert title_of_url(r) == '1|2|true|false', title_of_url(r)
}

fn test_url_searchparams_member() {
	r := eval(EvalRequest{
		source: "var u = new URL('https://ex.com/?token=abc'); document.title = u.searchParams.get('token');"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 8192 })
	assert r.ok, r.error
	assert title_of_url(r) == 'abc', title_of_url(r)
}
