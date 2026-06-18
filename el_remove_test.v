module vjs_core

fn test_el_remove_emits_remove_node() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div' }] }
	r := eval(EvalRequest{ source: "document.querySelector('#x').remove();", dom: dom },
		RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .remove_node && op.selector == '#x' {
			found = true
		}
	}
	assert found, r.ops.str()
}
