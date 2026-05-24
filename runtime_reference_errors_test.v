module veloscript_core

fn test_runtime_call_assignment_target_compound_and_updates_throw_reference_error() {
	source := 'function async() {} var a = ""; var b = ""; var c = ""; try { async() += 1; } catch (e) { a = e.name; } try { async()++; } catch (e) { b = e.name; } try { ++async(); } catch (e) { c = e.name; } a + ":" + b + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:ReferenceError:ReferenceError'
}

fn test_runtime_call_assignment_target_for_each_throws_reference_error() {
	source := 'function async() {} var a = ""; var b = ""; try { for (async() in [1]) {} } catch (e) { a = e.name; } try { for (async() of [1]) {} } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:ReferenceError'
}

fn test_runtime_call_assignment_target_matches_test262_function_wrappers() {
	source := 'function async() {} function catch_name(fn) { try { fn(); } catch (e) { return e.name; } return "none"; } catch_name(function() { async() = 1; }) + ":" + catch_name(function() { async() += 1; }) + ":" + catch_name(function() { async()++; }) + ":" + catch_name(function() { ++async(); }) + ":" + catch_name(function() { for (async() in [1]) {} }) + ":" + catch_name(function() { for (async() of [1]) {} });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:ReferenceError:ReferenceError:ReferenceError:ReferenceError:ReferenceError'
}

fn test_runtime_is_html_dda_annex_b_boolean_typeof_and_equality() {
	source := 'var x = $262.IsHTMLDDA; var and_value = x && unresolved; var nullish_value = x ?? unresolved; (x ? "bad" : "ok") + ":" + (x || 2) + ":" + (and_value === x) + ":" + (!x) + ":" + (typeof x) + ":" + (x == undefined) + ":" + (x == null) + ":" + (x === undefined) + ":" + (nullish_value === x);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok:2:true:true:undefined:true:true:false:true'
}

fn test_runtime_catches_thrown_value() {
	result := run('try { throw "boom"; } catch (err) { err; }', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'boom'
}

fn test_runtime_finally_runs_after_try() {
	result := run('var x = 0; try { x = 1; } finally { x = 2; } x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_catches_function_throw() {
	result := run('function f() { throw 4; } try { f(); } catch (e) { e + 1; }', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}
