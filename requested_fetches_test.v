module vjs_core

fn test_requested_fetches_recorded() {
	res := eval(EvalRequest{
		source: "fetch('/api/x.json'); fetch('/api/x.json'); fetch('/b');"
		url:    'https://e/'
	}, RuntimePolicy{
		max_source_bytes: 4096
		allow_network:    true
	})
	assert '/api/x.json' in res.requested_fetches, res.requested_fetches.str()
	assert '/b' in res.requested_fetches, res.requested_fetches.str()
	assert res.requested_fetches.len == 2, res.requested_fetches.str()
}
