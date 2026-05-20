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

fn test_runtime_template_literals_expand_expressions() {
	result := run('var name = "Velo"; var nums = [1, 2, 3]; `Hello \${name}:\${1 + 2}:\${nums.map(x => x * 2).join("-")}`;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Hello Velo:3:2-4-6'
}

fn test_runtime_spread_syntax_for_arrays_objects_and_calls() {
	result := run('function sum(a, b, c) { return a + b + c; } var a = [0, ...[1, 2], 3,]; var o = {a: 1}; var p = {...o, b: 2,}; a.join("-") + ":" + sum(...[1, 2, 3]) + ":" + (p.a + p.b) + ":" + [..."ab"].join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2-3:6:3:a-b'
}

fn test_runtime_rest_parameters_collect_remaining_args() {
	result := run('function sum(...nums) { return nums.reduce((acc, value) => acc + value, 0); } var join = (first, ...rest) => first + ":" + rest.join("-"); sum(1, 2, 3) + ":" + join("a", "b", "c");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:a:b-c'
}

fn test_runtime_default_parameters_evaluate_in_call_scope() {
	result := run('function greet(name = "Velo") { return `Hi \${name}`; } var mul = (x = 2, y = x + 1) => x * y; greet() + ":" + greet("JS") + ":" + mul() + ":" + mul(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Hi Velo:Hi JS:6:20'
}

fn test_runtime_object_shorthand_methods_and_function_properties() {
	result := run('var a = 2; var o = {a, add(x) { return this.a + x; }, f: x => x * 2}; o.a + ":" + o.add(3) + ":" + o.f(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:5:8'
}

fn test_runtime_basic_class_constructor_and_methods() {
	result := run('class Point { constructor(x = 1, y = 2) { this.x = x; this.y = y; } sum(...extra) { return this.x + this.y + extra.length; } } var p = new Point(3, 4); var q = new Point(); p.sum("a") + ":" + q.sum();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8:3'
}

fn test_runtime_basic_class_extends_inherits_constructor_and_methods() {
	result := run('class Point { constructor(x, y) { this.x = x; this.y = y; } sum() { return this.x + this.y; } } class NamedPoint extends Point { label() { return this.sum() + ":ok"; } } var p = new NamedPoint(3, 4); p.sum() + ":" + p.label();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:7:ok'
}

fn test_runtime_instanceof_for_named_constructors_and_classes() {
	result := run('function Box() {} class Point {} var b = new Box(); var p = new Point(); (b instanceof Box) + ":" + (p instanceof Point) + ":" + ({} instanceof Point);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_nullish_coalescing() {
	result := run('(null ?? "fallback") + ":" + (undefined ?? "u") + ":" + (0 ?? 5) + ":" + ("" ?? "x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback:u:0:'
}

fn test_runtime_optional_chaining_reads_members_and_indexes() {
	result := run('var missing = null; var o = {x: 2}; var a = [7]; (missing?.x ?? "fallback") + ":" + o?.x + ":" + missing?.[boom()] + ":" + a?.[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback:2:undefined:7'
}

fn test_runtime_optional_chaining_calls_functions_and_methods() {
	result := run('var maybe = null; var o = {v: 3, get() { return this.v; }}; var f = x => x + 1; (maybe?.(1) ?? "none") + ":" + f?.(4) + ":" + o.get?.();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'none:5:3'
}

fn test_runtime_optional_chaining_skips_dom_call_when_missing() {
	source := 'var missing = document.querySelector(".missing"); missing?.classList.add("on"); missing?.textContent ?? "fallback";'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 0
	assert result.value.display() == 'fallback'
}

fn test_runtime_object_destructuring_declarations() {
	result := run('var o = {a: 1, b: 2, c: 3}; let {a: x, b, ...rest} = o; x + ":" + b + ":" + Object.keys(rest).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:c'
}

fn test_runtime_array_destructuring_declarations() {
	result := run('let [first, second, ...tail] = [1, 2, 3, 4]; first + ":" + second + ":" + tail.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:3-4'
}

fn test_runtime_destructuring_assignment() {
	result := run('var a = 0; var b = 0; [a, b] = [3, 4]; var x = 0; ({a: x} = {a: 5}); a + ":" + b + ":" + x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:4:5'
}

fn test_runtime_destructuring_missing_values_are_undefined() {
	result := run('let {missing} = {}; let [first, second] = [1]; missing + ":" + second;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:undefined'
}

fn test_runtime_destructuring_null_object_fails_clearly() {
	result := run('let {a} = null;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('object destructuring target')
}

fn test_runtime_for_of_supports_destructuring_binding_patterns() {
	result := run('var out = ""; for (let {name} of [{name: "a"}, {name: "b"}]) { out += name; } for (let [left, right] of [[1, 2], [3, 4]]) { out += ":" + (left + right); } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:3:7'
}

fn test_runtime_for_of_supports_destructuring_assignment_patterns() {
	result := run('var first = 0; var second = 0; var out = ""; for ([first, second] of [[2, 3], [4, 5]]) { out += first + second; } out + ":" + first + ":" + second;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '59:4:5'
}

fn test_runtime_function_parameter_destructuring() {
	result := run('function label({name, score}, [first, second]) { return name + ":" + score + ":" + (first + second); } label({name: "Ada", score: 7}, [2, 3]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Ada:7:5'
}

fn test_runtime_arrow_parameter_destructuring_with_defaults() {
	result := run('var pick = ({name} = {name: "fallback"}) => name; pick({name: "Velo"}) + ":" + pick();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:fallback'
}

fn test_runtime_class_method_parameter_destructuring() {
	result := run('class Formatter { label({name}, [score]) { return name + ":" + score; } } var f = new Formatter(); f.label({name: "JS"}, [9]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'JS:9'
}

fn test_runtime_object_method_parameter_destructuring() {
	result := run('var o = {label({name}, [score]) { return name + ":" + score; }}; o.label({name: "Obj"}, [8]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Obj:8'
}

fn test_runtime_json_parse_reads_objects_arrays_and_primitives() {
	result := run('var data = JSON.parse("{\\"name\\":\\"Velo\\",\\"nums\\":[1,2],\\"flag\\":true,\\"none\\":null}"); data.name + ":" + data.nums[1] + ":" + data.flag + ":" + (data.none === null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:2:true:true'
}

fn test_runtime_json_stringify_serializes_nested_values() {
	result := run('JSON.stringify({b: [2, true, null], a: "x"});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"a":"x","b":[2,true,null]}'
}

fn test_runtime_json_stringify_turns_array_undefined_to_null() {
	result := run('JSON.stringify([1, undefined, null]);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[1,null,null]'
}

fn test_runtime_json_stringify_omits_undefined_object_fields() {
	result := run('JSON.stringify({a: undefined, b: 1});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"b":1}'
}

fn test_runtime_json_stringify_root_undefined_returns_undefined() {
	result := run('JSON.stringify(undefined);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_json_parse_invalid_input_fails_clearly() {
	result := run('JSON.parse("{bad}");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('JSON')
}

fn test_runtime_global_primitive_conversions() {
	result := run('Number("42") + ":" + String(true) + ":" + Boolean(0) + ":" + Boolean("x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '42:true:false:true'
}

fn test_runtime_global_number_parsers_and_checks() {
	result := run('parseInt("42px") + ":" + parseFloat("3.5x") + ":" + isNaN(Number("x")) + ":" + isFinite(5);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '42:3.5:true:true'
}

fn test_runtime_number_and_string_static_helpers() {
	result := run('Number.isNaN(Number("x")) + ":" + Number.isFinite(3) + ":" + String.fromCharCode(86, 83);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:VS'
}
