module veloscript_core

fn test_runtime_functions_capture_outer_values() {
	result := run('function makeAdder(x) { return function (y) { return x + y; }; } var add3 = makeAdder(3); add3(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_arrows_capture_outer_values() {
	result := run('var base = 5; var addBase = x => x + base; addBase(2);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_closure_state_persists_between_calls() {
	result := run('function makeCounter() { var n = 0; return function () { n += 1; return n; }; } var next = makeCounter(); next() + ":" + next();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2'
}

fn test_runtime_nested_closure_mutation_updates_active_sibling_closure() {
	source := 'function outer() { var pos = 18; var bump = function() { pos = 23; }; var read = function() { bump(); return pos; }; var eat = function() { if (read() === 23) { pos += 4; return pos; } return -1; }; return eat() + ":" + pos; } outer();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '27:27'
}

fn test_runtime_function_declaration_closure_sees_final_var_binding() {
	result := run('(function(){ var x = 7; function read(){ return x; } return read; })()();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_hoisted_sibling_function_closure_survives_return() {
	result := run('(function(){ function first(){ return second(); } function second(){ return 7; } return first; })()();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_object_method_closure_sees_bound_local_object() {
	result := run('function make() { var item = { name: "item", check() { return this === item; } }; return item.check(); } make();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_sibling_method_closures_share_live_outer_state() {
	result := run('function make() { var log = []; var first = { push() { log.push("first"); } }; var second = { push() { log.push("second"); } }; second.push(); first.push(); return log.join("-"); } make();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'second-first'
}

fn test_runtime_array_higher_order_methods() {
	result := run('var a = [1, 2, 3, 4]; var mapped = a.map(x => x * 2).join("-"); var filtered = a.filter(x => x > 2).join("-"); var total = a.reduce((sum, x) => sum + x, 0); mapped + ":" + filtered + ":" + total + ":" + a.includes(3) + ":" + a.indexOf(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-4-6-8:3-4:10:true:3'
}

fn test_runtime_array_for_each_callback_can_mutate_outer_state() {
	result := run('var total = 0; [1, 2, 3].forEach(x => { total += x; }); total;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_closure_capture_survives_shadowed_parameter_name() {
	source := 'function outer(value) { function helper(callback) { var value = "shadow"; return callback(); } return helper(() => value); } outer("captured");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'captured'
}

fn test_runtime_function_prototype_call_bind_supports_array_prototype_values_seed() {
	result := run('var obj = {length: 1}; obj[0] = "x"; var includes = Function.prototype.call.bind(Array.prototype.includes); includes(obj, "x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_optional_catch_binding_accepts_empty_catch_seed() {
	result := run('var ok = "no"; try { throw 1; } catch { ok = "yes"; } ok;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'yes'
}
