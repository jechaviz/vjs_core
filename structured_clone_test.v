module vjs_core

fn test_structured_clone_deep() {
	r := eval(EvalRequest{
		source: "var a = { n: 5, nested: { k: 'v' } }; var b = structuredClone(a); b.n = 9; b.nested.k = 'changed'; document.title = a.n + '|' + b.n + '|' + a.nested.k + '|' + b.nested.k;"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut t := ''
	for op in r.ops {
		if op.kind == .set_title {
			t = op.value
		}
	}
	assert t == '5|9|v|changed', t
}
