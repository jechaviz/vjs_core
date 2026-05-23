module veloscript_core

fn test_runtime_emits_title_operation() {
	result := run('document.title = "Demo";', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == 'Demo'
}

fn test_runtime_query_selector_text_content() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:   'msg'
				tag:  'p'
				text: 'old'
			},
		]
	}
	result := run('let el = document.querySelector("#msg"); el.textContent = "Hola";', dom,
		strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_text
	assert result.ops[0].selector == '#msg'
	assert result.ops[0].value == 'Hola'
}

fn test_runtime_class_list_event_and_timer_are_operations() {
	dom := DomSnapshot{
		nodes: [
			DomNode{
				id:      'btn'
				tag:     'button'
				classes: ['action']
			},
		]
	}
	source := 'let el = document.querySelector(".action"); el.classList.add("on"); el.addEventListener("click", function () { el.textContent = "clicked"; }); setTimeout(function () { document.title = "late"; }, 10);'
	result := run(source, dom, strict_policy())
	assert result.ok
	assert result.ops.len == 3
	assert result.ops[0].kind == .add_class
	assert result.ops[1].kind == .add_event
	assert result.ops[2].kind == .timer
	assert result.ops[2].delay_ms == 10
}

fn test_runtime_policy_blocks_timers() {
	result := run('setTimeout(function () {}, 1);', empty_dom(), tiny_policy())
	assert !result.ok
	assert result.error.contains('timers blocked')
}

fn test_runtime_step_limit_reports_error() {
	result := run('let a = "x"; let b = "y"; let c = a + b;', empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        2
		max_dom_nodes:    128
	})
	assert !result.ok
	assert result.error.contains('step limit')
}

fn test_runtime_wall_time_limit_reports_error() {
	result := run('while (true) { var x = 1; }', empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        1000000
		max_runtime_ms:   1
		max_dom_nodes:    128
	})
	assert !result.ok
	assert result.error.contains('time limit')
}

fn test_runtime_uses_numeric_addition_for_numbers() {
	result := run('1 + 2 * 3;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_concatenates_when_plus_sees_string() {
	result := run('"a" + 1;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1'
}

fn test_runtime_returns_undefined_for_missing_property() {
	result := run('({}).missing;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_if_true_runs_block() {
	result := run('if (true) { document.title = "x"; }', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].kind == .set_title
	assert result.ops[0].value == 'x'
}

fn test_runtime_if_false_skips_block() {
	result := run('if (false) { document.title = "x"; }', empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 0
	assert result.value.display() == 'undefined'
}

fn test_runtime_if_accepts_single_statement_bodies_seed() {
	result := run('function pick(x) { if (x) return 1; else return 2; } pick(false) + ":" + pick(true);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:1'
}

fn test_runtime_if_else_runs_false_branch() {
	result := run('var x = ""; if (false) { x = "yes"; } else { x = "no"; } x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'no'
}

fn test_runtime_while_loop_updates_state() {
	result := run('var i = 3; var sum = 0; while (i) { sum = sum + i; i = i - 1; } sum;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_for_loop_updates_state() {
	result := run('var sum = 0; for (var i = 0; i < 4; i = i + 1) { sum = sum + i; } sum;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_for_loop_accepts_single_statement_body() {
	source := 'var obj = { length: 2 }; var arr = [3, 4]; for (var i = 0; i < obj.length; i++) obj[i] = arr[i]; obj[0] + ":" + obj[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:4'
}

fn test_runtime_var_declaration_accepts_comma_list_seed() {
	result := run('function f() { var a, b = 2, c; a = 1; c = 3; return a + b + c; } f();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_assigns_nested_function_prototype_member_seed() {
	result := run('function F() {} F.prototype.label = "ok"; F.prototype.label + ":" + Object.keys(F).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok:0'
}

fn test_runtime_calls_user_function() {
	result := run('function add(a, b) { return a + b; } add(2, 3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_has_local_params() {
	result := run('let x = 1; function f(x) { return x + 1; } f(4);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_can_touch_dom() {
	result := run('function set(t) { document.title = t; } set("Hi");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == 'Hi'
}

fn test_runtime_reads_array_index_and_length() {
	result := run('var a = [1, 2, 3]; a[1] + a.length;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_assigns_array_index() {
	result := run('var a = [1, 2]; a[1] = 5; a[1];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_assigns_object_property() {
	result := run('var o = {a: 1}; o.b = 2; o["b"];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_supports_post_increment_statement() {
	result := run('var i = 0; i++; i;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_supports_post_increment_expression() {
	result := run('var i = 0; var values = [4, 5]; values[i++] + ":" + i;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '4:1'
}

fn test_runtime_supports_compound_assignment() {
	result := run('var x = 2; x += 3; x *= 2; x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_break_exits_loop() {
	result := run('var i = 0; while (true) { i++; if (i === 3) { break; } } i;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_continue_skips_to_next_iteration() {
	result := run('var i = 0; var s = 0; while (i < 4) { i++; if (i === 2) { continue; } s += i; } s;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_do_while_runs_once() {
	result := run('var i = 0; do { i++; } while (false); i;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_hoists_function_declaration() {
	result := run('var r = add(2, 5); function add(a, b) { return a + b; } r;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_invokes_function_expression() {
	result := run('(function (x) { return x + 1; })(4);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_typeof_and_conditional_operator() {
	result := run('typeof missing === "undefined" ? "ok" : "bad";', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok'
}

fn test_runtime_assignment_expression_returns_value() {
	result := run('var x = 0; var y = (x = 4); x + y;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_call_assignment_target_throws_reference_error_before_rhs() {
	source := 'var fCalled = false; var valueOfCalled = false; var gCalled = false; function f() { fCalled = true; return { valueOf: function() { valueOfCalled = true; return 1; } }; } function g() { gCalled = true; return 1; } var caught = ""; try { f() = g(); } catch (e) { caught = e.name; } caught + ":" + fCalled + ":" + valueOfCalled + ":" + gCalled;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError:true:false:false'
}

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

fn test_runtime_array_push_pop_join() {
	result := run('var a = [1]; a.push(2); var x = a.pop(); a.join("-") + ":" + x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '1:2'
}

fn test_runtime_string_and_math_builtins() {
	result := run('"abc".charAt(1) + ":" + "abc".length + ":" + Math.max(2, 5);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'b:3:5'
}

fn test_runtime_array_is_array() {
	result := run('Array.isArray([1]) && !Array.isArray({});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_new_binds_this_and_returns_object() {
	result := run('function Point(x) { this.x = x; } var p = new Point(7); p.x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_constructor_return_object_overrides_this() {
	result := run('function Box() { this.x = 1; return {x: 3}; } var b = new Box(); b.x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_object_keys_and_has_own_property() {
	result := run('var o = {b: 2, a: 1}; Object.keys(o).join(",") + ":" + o.hasOwnProperty("a") + ":" + o.hasOwnProperty("z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a,b:true:false'
}

fn test_runtime_array_shift_unshift_and_slice() {
	result := run('var a = [2, 3]; var len = a.unshift(1); var first = a.shift(); a.slice(0).join("-") + ":" + first + ":" + len;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3:1:3'
}

fn test_runtime_string_index_of_and_slice() {
	result := run('"veloscript".indexOf("script") + ":" + "veloscript".slice(4, 10);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '4:script'
}

fn test_runtime_in_operator_checks_objects_and_arrays() {
	result := run('var o = {ready: true}; var a = ["x"]; ("ready" in o) + ":" + ("missing" in o) + ":" + (0 in a) + ":" + ("length" in a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:true'
}

fn test_runtime_switch_matches_breaks_and_falls_through() {
	result := run('var out = ""; var x = 2; switch (x) { case 1: out = "one"; break; case 2: out += "two"; case 3: out += "-three"; break; default: out = "default"; } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'two-three'
}

fn test_runtime_switch_uses_default_when_no_case_matches() {
	result := run('var out = ""; switch ("z") { case "a": out = "a"; break; default: out = "fallback"; } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback'
}

fn test_runtime_for_in_iterates_object_and_array_keys() {
	result := run('var out = ""; var o = {b: 2, a: 1}; for (var k in o) { out += k; } var indexes = ""; for (var i in [4, 5]) { indexes += i; } out + ":" + indexes;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:01'
}

fn test_runtime_for_of_iterates_array_values_and_string_chars() {
	result := run('var sum = 0; for (var x of [1, 2, 3]) { if (x === 2) { continue; } sum += x; } var s = ""; for (var ch of "ab") { s += ch; } sum + ":" + s;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:ab'
}

fn test_runtime_arrow_functions_support_expression_and_block_bodies() {
	result := run('var add = (a, b) => a + b; var inc = x => { return x + 1; }; add(2, 3) + ":" + inc(4) + ":" + (() => "ok")();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:5:ok'
}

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

fn test_runtime_prefix_update_and_arguments_object_seed() {
	result := run('function count() { var i = 0; ++i; return i + ":" + arguments.length; } count(1, 2, 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3'
}

fn test_runtime_arguments_object_is_lazy_but_available_to_defaults() {
	result := run('function count(a = arguments.length) { return a; } count(undefined, 2, 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_test262_harness_accelerators_replace_assert_hot_path() {
	source := 'function assert(value) { throw new Test262Error("slow"); } assert.sameValue = function(a, b) { throw new Test262Error("slow same"); }; assert.notSameValue = function(a, b) { throw new Test262Error("slow not"); }; assert(true); assert.sameValue(NaN, NaN); var caught = ""; try { assert.notSameValue(1, 1); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Test262Error'
}

fn test_runtime_test262_harness_accelerators_replace_compare_array() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.compareArray = function() { throw new Test262Error("slow compare"); }; assert.compareArray([1, NaN], [1, NaN]); var caught = ""; try { assert.compareArray([1], [2]); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Test262Error'
}

fn test_runtime_test262_compare_array_handles_typed_array_values_without_display() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.compareArray = function() { throw new Test262Error("slow compare"); }; var ta = new Uint8Array([1, 2]); assert.compareArray([ta, ta], [ta, ta]); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_user_constructor_instances_match_instanceof_seed() {
	result := run('function E(message) { if (!(this instanceof E)) return new E(message); this.message = message; } var e = new E("ok"); (e instanceof E) + ":" + e.message;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:ok'
}

fn test_runtime_array_includes_handles_sparse_tolength_boundary_seed() {
	result := run('var obj = {"9007199254740990": "c", length: 9007199254740991}; Array.prototype.includes.call(obj, "c", 9007199254740990);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}
