module veloscript_core

fn test_runtime_annex_b_direct_eval_skips_nested_block_lexical_collision() {
	source := 'var seen = ""; (function() { eval("{ let f = 123; { function f() { return 7; } } } try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_annex_b_direct_eval_skips_for_lexical_collision() {
	source := 'var seen = ""; (function() { eval("for (let f; ; ) {{ function f() { return 7; } } break; } try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_annex_b_direct_eval_skips_for_in_lexical_collision() {
	source := 'var seen = ""; (function() { eval("for (let f in { key: 0 }) {{ function f() { return 7; } }} try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_undefined_identifier_throws_reference_error() {
	source := 'var name = ""; try { missingBinding; } catch (e) { name = e.name; } name + ":" + typeof missingBinding;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}

fn test_runtime_annex_b_direct_eval_skips_if_function_block_lexical_collision() {
	source := 'var seen = ""; (function() { eval("{ let f = 1; if (true) function f() { return 2; } else function _f() {} } try { f; } catch (e) { seen = e.name + \\":\\" + typeof f; }"); }()); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:undefined'
}
