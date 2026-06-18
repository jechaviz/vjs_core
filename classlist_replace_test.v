module vjs_core

fn cl_ops(res RunResult) []string {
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

fn test_classlist_replace() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div', classes: ['old'] }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r := eval(EvalRequest{ source: "document.querySelector('#x').classList.replace('old', 'new');", dom: dom }, pol)
	assert r.ok, r.error
	assert cl_ops(r) == ['remove:old', 'add:new'], r.ops.str()
	assert r.value.display() == 'true', r.value.display()
	r2 := eval(EvalRequest{ source: "document.querySelector('#x').classList.replace('absent', 'new');", dom: dom }, pol)
	assert cl_ops(r2) == [], r2.ops.str()
	assert r2.value.display() == 'false', r2.value.display()
}
