module vjs_core

// title_ops returns the set_title op values produced by a run, so tests can
// observe that an event handler actually executed and mutated document state.
fn title_ops(res RunResult) []string {
	mut out := []string{}
	for op in res.ops {
		if op.kind == .set_title {
			out << op.value
		}
	}
	return out
}

fn test_member_access_on_undefined_throws_type_error() {
	res := run('var a; a.x;', empty_dom(), strict_policy())
	assert !res.ok, res.value.display()
	assert res.error == "uncaught TypeError: Cannot read properties of undefined (reading 'x')", res.error
}

fn test_member_access_on_null_throws_type_error() {
	res := run('var a = null; a.foo;', empty_dom(), strict_policy())
	assert !res.ok, res.value.display()
	assert res.error == "uncaught TypeError: Cannot read properties of null (reading 'foo')", res.error
}

fn test_index_access_on_null_throws_type_error() {
	res := run('var a = null; a[0];', empty_dom(), strict_policy())
	assert !res.ok, res.value.display()
	assert res.error == "uncaught TypeError: Cannot read properties of null (reading '0')", res.error
}

fn test_index_access_on_undefined_throws_type_error() {
	res := run('var a; a["k"];', empty_dom(), strict_policy())
	assert !res.ok, res.value.display()
	assert res.error == "uncaught TypeError: Cannot read properties of undefined (reading 'k')", res.error
}

fn test_member_access_on_defined_object_still_works() {
	res := run('var o = { x: 41 }; o.x + 1;', empty_dom(), strict_policy())
	assert res.ok, res.error
	assert res.value.display() == '42', res.value.display()
}

fn test_index_access_on_defined_object_still_works() {
	res := run('var o = { k: "v" }; o["k"];', empty_dom(), strict_policy())
	assert res.ok, res.error
	assert res.value.display() == 'v', res.value.display()
}

fn test_dom_content_loaded_listener_fires() {
	res := run("document.addEventListener('DOMContentLoaded', function() { document.title = 'ready'; });",
		empty_dom(), strict_policy())
	assert res.ok, res.error
	assert title_ops(res) == ['ready'], res.ops.str()
}

fn test_window_load_listener_fires() {
	res := run("window.addEventListener('load', function() { document.title = 'loaded'; });",
		empty_dom(), strict_policy())
	assert res.ok, res.error
	assert title_ops(res) == ['loaded'], res.ops.str()
}

fn test_remove_event_listener_prevents_dispatch() {
	src := "function h() { document.title = 'should-not-fire'; }
document.addEventListener('DOMContentLoaded', h);
document.removeEventListener('DOMContentLoaded', h);"
	res := run(src, empty_dom(), strict_policy())
	assert res.ok, res.error
	assert title_ops(res) == [], res.ops.str()
}

fn test_element_listener_dispatch_runs_callback() {
	dom := DomSnapshot{
		nodes: [DomNode{
			id:  'btn'
			tag: 'button'
		}]
	}
	src := "var b = document.querySelector('#btn');
b.addEventListener('click', function() { document.title = 'clicked'; });
b.dispatchEvent(new Event('click'));"
	res := run(src, dom, strict_policy())
	assert res.ok, res.error
	assert title_ops(res) == ['clicked'], res.ops.str()
}

fn test_dispatch_event_returns_true_when_not_cancelled() {
	src := "document.addEventListener('ping', function() {});
document.dispatchEvent(new Event('ping'));"
	res := run(src, empty_dom(), strict_policy())
	assert res.ok, res.error
	assert res.value.display() == 'true', res.value.display()
}

fn test_once_listener_fires_only_on_first_dispatch() {
	src := "var n = 0;
document.addEventListener('tick', function() { n = n + 1; }, { once: true });
document.dispatchEvent(new Event('tick'));
document.dispatchEvent(new Event('tick'));
n;"
	res := run(src, empty_dom(), strict_policy())
	assert res.ok, res.error
	assert res.value.display() == '1', res.value.display()
}

fn test_listener_count_diagnostic_reports_registrations() {
	res := run("document.addEventListener('DOMContentLoaded', function() {});",
		empty_dom(), strict_policy())
	assert res.ok, res.error
	mut found := false
	for diagnostic in res.diagnostics {
		if diagnostic == 'veloscript.event_listeners=1' {
			found = true
		}
	}
	assert found, res.diagnostics.str()
}
