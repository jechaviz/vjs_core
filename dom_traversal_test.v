module vjs_core

// tree_dom builds a small structured snapshot:
//   #root (0) -> [ #a (1), #b (2) ]
fn tree_dom() DomSnapshot {
	return DomSnapshot{
		nodes: [
			DomNode{ id: 'root', tag: 'div', child_indices: [1, 2] },
			DomNode{ id: 'a', tag: 'span', parent_index: 0 },
			DomNode{ id: 'b', tag: 'span', parent_index: 0 },
		]
	}
}

fn trav_eval(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/', dom: tree_dom() }, RuntimePolicy{ max_source_bytes: 8192 })
}

fn trav_title(r RunResult) string {
	mut title := ''
	for op in r.ops {
		if op.kind == .set_title {
			title = op.value
		}
	}
	return title
}

fn test_children_and_count() {
	r := trav_eval("document.title = document.querySelector('#root').children.length + ':' + document.querySelector('#root').childElementCount;")
	assert r.ok, r.error
	assert trav_title(r) == '2:2', trav_title(r)
}

fn test_first_element_child() {
	r := trav_eval("document.title = document.querySelector('#root').firstElementChild.id;")
	assert r.ok, r.error
	assert trav_title(r) == 'a', trav_title(r)
}

fn test_last_element_child() {
	r := trav_eval("document.title = document.querySelector('#root').lastElementChild.id;")
	assert r.ok, r.error
	assert trav_title(r) == 'b', trav_title(r)
}

fn test_next_element_sibling() {
	r := trav_eval("document.title = document.querySelector('#a').nextElementSibling.id;")
	assert r.ok, r.error
	assert trav_title(r) == 'b', trav_title(r)
}

fn test_previous_element_sibling() {
	r := trav_eval("document.title = document.querySelector('#b').previousElementSibling.id;")
	assert r.ok, r.error
	assert trav_title(r) == 'a', trav_title(r)
}

fn test_next_sibling_of_last_is_null() {
	r := trav_eval("var s = document.querySelector('#b').nextElementSibling; document.title = (s === null) ? 'null' : 'notnull';")
	assert r.ok, r.error
	assert trav_title(r) == 'null', trav_title(r)
}

fn test_parent_element() {
	r := trav_eval("document.title = document.querySelector('#a').parentElement.id;")
	assert r.ok, r.error
	assert trav_title(r) == 'root', trav_title(r)
}

// A child read from .children can be further mutated by its own selector.
fn test_children_addressable() {
	r := trav_eval("document.querySelector('#root').children[1].classList.add('on');")
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .add_class && op.selector == '#b' && op.value == 'on' {
			found = true
		}
	}
	assert found, r.ops.str()
}

// A flat snapshot (no recorded structure) reports no relatives rather than
// guessing document order.
fn test_flat_snapshot_no_relatives() {
	flat := DomSnapshot{ nodes: [DomNode{ id: 'solo', tag: 'div' }] }
	r := eval(EvalRequest{
		source: "var n = document.querySelector('#solo').firstElementChild; document.title = (n === null) ? 'null' : 'x';"
		dom:    flat
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut title := ''
	for op in r.ops {
		if op.kind == .set_title {
			title = op.value
		}
	}
	assert title == 'null', title
}
