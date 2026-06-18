module vjs_core

fn test_dataset_read_write() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div', attrs: {
		'data-foo': 'bar'
	} }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r := eval(EvalRequest{ source: "document.querySelector('#x').dataset.foo;", dom: dom }, pol)
	assert r.ok, r.error
	assert r.value.display() == 'bar', r.value.display()
	w := eval(EvalRequest{ source: "document.querySelector('#x').dataset.bazQux = 'hi';", dom: dom }, pol)
	assert w.ok, w.error
	mut found := false
	for op in w.ops {
		if op.kind == .set_attr && op.name == 'data-baz-qux' && op.value == 'hi' {
			found = true
		}
	}
	assert found, w.ops.str()
}
