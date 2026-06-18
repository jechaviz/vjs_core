module vjs_core

fn test_insert_adjacent_html() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div' }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r := eval(EvalRequest{ source: "document.querySelector('#x').insertAdjacentHTML('beforeend', '<span>hi</span>');", dom: dom }, pol)
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .append_child && op.value == '<span>hi</span>' {
			found = true
		}
	}
	assert found, r.ops.str()
}
