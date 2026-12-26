module vjs_core

fn mo_eval(src string, dom DomSnapshot) RunResult {
	return eval(EvalRequest{ source: src, url: 'https://e/', dom: dom }, RuntimePolicy{ max_source_bytes: 8192 })
}

fn mo_title(r RunResult) string {
	mut title := ''
	for op in r.ops {
		if op.kind == .set_title {
			title = op.value
		}
	}
	return title
}

fn one_div() DomSnapshot {
	return DomSnapshot{ nodes: [DomNode{ id: 'x', tag: 'div' }] }
}

// Attribute mutation on the observed element yields one attributes record.
fn test_mutation_observer_attribute_record() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { attributes: true });" +
		"document.querySelector('#x').setAttribute('data-k', 'v');" +
		"var recs = o.takeRecords();" +
		"document.title = recs.length + ':' + recs[0].type + ':' + recs[0].attributeName;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1:attributes:data-k', mo_title(r)
}

// takeRecords drains: a second call after no further mutation returns 0.
fn test_mutation_observer_take_records_drains() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { attributes: true });" +
		"document.querySelector('#x').setAttribute('a', 'b');" +
		"var first = o.takeRecords().length;" +
		"var second = o.takeRecords().length;" +
		"document.title = first + ',' + second;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1,0', mo_title(r)
}

// childList option captures appendChild but ignores attribute mutations.
fn test_mutation_observer_childlist_only() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { childList: true });" +
		"document.querySelector('#x').setAttribute('a', 'b');" +
		"document.querySelector('#x').appendChild(document.createElement('span'));" +
		"var recs = o.takeRecords();" +
		"document.title = recs.length + ':' + recs[0].type;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1:childList', mo_title(r)
}

// classList mutations register as attribute records on `class`.
fn test_mutation_observer_classlist_is_attribute() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { attributes: true });" +
		"document.querySelector('#x').classList.add('on');" +
		"var recs = o.takeRecords();" +
		"document.title = recs.length + ':' + recs[0].attributeName;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1:class', mo_title(r)
}

// disconnect() clears the pending queue: takeRecords after disconnect is empty.
fn test_mutation_observer_disconnect_clears() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { attributes: true });" +
		"document.querySelector('#x').setAttribute('a', 'b');" +
		"o.disconnect();" +
		"document.title = '' + o.takeRecords().length;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '0', mo_title(r)
}

// Inline-style writes surface as attributes records on `style`.
fn test_mutation_observer_style_is_attribute() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document.querySelector('#x'), { attributes: true });" +
		"document.querySelector('#x').style.color = 'red';" +
		"var recs = o.takeRecords();" +
		"document.title = recs.length + ':' + recs[0].attributeName;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1:style', mo_title(r)
}

// A document-level observer (empty target) sees mutations on any element.
fn test_mutation_observer_document_matches_any() {
	src := "var o = new MutationObserver(function(){});" +
		"o.observe(document, { attributes: true });" +
		"document.querySelector('#x').setAttribute('a', 'b');" +
		"document.title = '' + o.takeRecords().length;"
	r := mo_eval(src, one_div())
	assert r.ok, r.error
	assert mo_title(r) == '1', mo_title(r)
}
