module vjs_core

fn test_qsa_foreach() {
	dom := DomSnapshot{ nodes: [
		DomNode{ id: 'a', tag: 'div', classes: ['item'] },
		DomNode{ id: 'b', tag: 'div', classes: ['item'] },
	] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r := eval(EvalRequest{
		source: "document.querySelectorAll('.item').forEach(function(el){ el.classList.add('on'); });"
		dom:    dom
	}, pol)
	assert r.ok, r.error
	mut adds := 0
	for op in r.ops {
		if op.kind == .add_class && op.value == 'on' {
			adds++
		}
	}
	// expect one add_class per matched element (2)
	assert adds == 2, 'add_class count=${adds} ops=${r.ops.str()}'
}
