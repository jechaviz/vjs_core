module vjs_core

fn classlist_ops(res RunResult) []string {
	mut out := []string{}
	for op in res.ops {
		if op.kind == .add_class {
			out << 'add:' + op.value
		}
		if op.kind == .remove_class {
			out << 'remove:' + op.value
		}
	}
	return out
}

fn test_classlist_toggle_and_contains() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div', classes: ['active'] }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r1 := eval(EvalRequest{ source: "document.querySelector('#x').classList.toggle('active');", dom: dom }, pol)
	assert r1.ok, r1.error
	assert classlist_ops(r1) == ['remove:active'], r1.ops.str()
	r2 := eval(EvalRequest{ source: "document.querySelector('#x').classList.toggle('fresh');", dom: dom }, pol)
	assert r2.ok, r2.error
	assert classlist_ops(r2) == ['add:fresh'], r2.ops.str()
	r3 := eval(EvalRequest{ source: "document.querySelector('#x').classList.contains('active');", dom: dom }, pol)
	assert r3.ok, r3.error
	assert r3.value.display() == 'true', r3.value.display()
	r4 := eval(EvalRequest{ source: "document.querySelector('#x').classList.contains('nope');", dom: dom }, pol)
	assert r4.value.display() == 'false', r4.value.display()
}
