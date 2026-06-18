module vjs_core

fn style_op(res RunResult) string {
	for op in res.ops {
		if op.kind == .set_style {
			return op.name + '=' + op.value
		}
	}
	return ''
}

fn test_style_set_property() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div', attrs: {
		'style': 'color: blue'
	} }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r1 := eval(EvalRequest{ source: "document.querySelector('#x').style.setProperty('background-color', 'red');", dom: dom }, pol)
	assert r1.ok, r1.error
	assert style_op(r1) == 'background-color=red', r1.ops.str()
	r2 := eval(EvalRequest{ source: "document.querySelector('#x').style.getPropertyValue('color');", dom: dom }, pol)
	assert r2.ok, r2.error
	assert r2.value.display() == 'blue', r2.value.display()
}
