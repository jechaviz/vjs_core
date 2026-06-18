module vjs_core

fn test_get_computed_style() {
	dom := DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div', attrs: {
		'style': 'color: green; margin-top: 4px'
	} }] }
	pol := RuntimePolicy{ max_source_bytes: 4096 }
	r := eval(EvalRequest{ source: "getComputedStyle(document.querySelector('#x')).getPropertyValue('color');", dom: dom }, pol)
	assert r.ok, r.error
	assert r.value.display() == 'green', r.value.display()
	r2 := eval(EvalRequest{ source: "getComputedStyle(document.querySelector('#x')).marginTop;", dom: dom }, pol)
	assert r2.ok, r2.error
	assert r2.value.display() == '4px', r2.value.display()
}
