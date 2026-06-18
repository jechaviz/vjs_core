module vjs_core

fn test_remove_child() {
	dom := DomSnapshot{ nodes: [
		DomNode{ id: 'parent', tag: 'div' },
		DomNode{ id: 'kid', tag: 'span' },
	] }
	r := eval(EvalRequest{
		source: "document.querySelector('#parent').removeChild(document.querySelector('#kid'));"
		dom:    dom
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .remove_node && op.selector == '#kid' {
			found = true
		}
	}
	assert found, r.ops.str()
}
