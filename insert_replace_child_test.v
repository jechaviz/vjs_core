module vjs_core

fn irc_dom() DomSnapshot {
	return DomSnapshot{
		nodes: [
			DomNode{ id: 'parent', tag: 'div' },
			DomNode{ id: 'ref', tag: 'span' },
			DomNode{ id: 'old', tag: 'em' },
		]
	}
}

fn irc_eval(src string) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/', dom: irc_dom() }, RuntimePolicy{ max_source_bytes: 8192 })
}

// insertBefore(newNode, refNode) emits an insert_before op anchored at the
// reference element with the serialized new element as its value.
fn test_insert_before_with_ref() {
	src := "var n = document.createElement('b'); n.textContent = 'hi';" +
		"document.querySelector('#parent').insertBefore(n, document.querySelector('#ref'));"
	r := irc_eval(src)
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .insert_before && op.selector == '#ref' && op.value.contains('<b>hi</b>') {
			found = true
		}
	}
	assert found, r.ops.str()
}

// insertBefore with a null reference falls back to append_child on the parent.
fn test_insert_before_null_ref_appends() {
	src := "var n = document.createElement('b');" +
		"document.querySelector('#parent').insertBefore(n, null);"
	r := irc_eval(src)
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .append_child && op.selector == '#parent' {
			found = true
		}
	}
	assert found, r.ops.str()
}

// replaceChild(newNode, oldNode) emits a replace_child op targeting the old
// element with the serialized new element as its value.
fn test_replace_child() {
	src := "var n = document.createElement('i'); n.textContent = 'z';" +
		"document.querySelector('#parent').replaceChild(n, document.querySelector('#old'));"
	r := irc_eval(src)
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .replace_child && op.selector == '#old' && op.value.contains('<i>z</i>') {
			found = true
		}
	}
	assert found, r.ops.str()
}

// replaceChild returns the old node (spec return value).
fn test_replace_child_returns_old() {
	src := "var n = document.createElement('i');" +
		"var removed = document.querySelector('#parent').replaceChild(n, document.querySelector('#old'));" +
		"removed.setAttribute('marked', '1');"
	r := irc_eval(src)
	assert r.ok, r.error
	mut found := false
	for op in r.ops {
		if op.kind == .set_attr && op.selector == '#old' && op.name == 'marked' {
			found = true
		}
	}
	assert found, r.ops.str()
}
