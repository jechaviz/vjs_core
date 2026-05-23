module veloscript_core

fn test_runtime_template_literals_expand_expressions() {
	result := run('var name = "Velo"; var nums = [1, 2, 3]; `Hello \${name}:\${1 + 2}:\${nums.map(x => x * 2).join("-")}`;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Hello Velo:3:2-4-6'
}

fn test_runtime_template_expression_preserves_legacy_octal_string_escape() {
	source := '`' + '$' + '{' + "'\\07'" + '}` === String.fromCharCode(7);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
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

fn test_runtime_destructuring_defaults_only_for_undefined_values() {
	source := 'var count = 0; function next(){ count += 1; return count + 40; } var x; ([x = next()] = []); var base = {}; ([base.y = next()] = [undefined]); x + ":" + base.y + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '41:42:2'
}

fn test_runtime_destructuring_defaults_preserve_is_html_dda() {
	source := 'var IsHTMLDDA = $262.IsHTMLDDA; var count = 0; function next(){ count += 1; } var x; ([x = next()] = [IsHTMLDDA]); var base = {}; ([base.y = next()] = [IsHTMLDDA]); (x === IsHTMLDDA) + ":" + (base.y === IsHTMLDDA) + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:0'
}

fn test_runtime_object_destructuring_defaults_preserve_is_html_dda() {
	source := 'var IsHTMLDDA = $262.IsHTMLDDA; var count = 0; function next(){ count += 1; } var x; ({x = next()} = {x: IsHTMLDDA}); (x === IsHTMLDDA) + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0'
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

fn test_runtime_json_parse_unicode_and_control_escapes() {
	result := run('var controls = JSON.parse("\\"\\\\b\\\\f\\\\n\\""); JSON.parse("\\"\\\\u0056\\\\u0065\\\\u006c\\\\u006f\\"") + ":" + (JSON.parse("\\"\\\\uD83D\\\\uDE00\\"") === String.fromCodePoint(128512)) + ":" + controls.charCodeAt(0) + ":" + controls.charCodeAt(1) + ":" + controls.charCodeAt(2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Velo:true:8:12:10'
}

fn test_runtime_json_stringify_serializes_nested_values() {
	result := run('JSON.stringify({b: [2, true, null], a: "x"});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"a":"x","b":[2,true,null]}'
}

fn test_runtime_json_stringify_escapes_control_characters() {
	result := run('var actual = JSON.stringify("a" + String.fromCodePoint(8) + String.fromCodePoint(12) + String.fromCodePoint(1)); var expected = String.fromCharCode(34) + "a\\\\b\\\\f\\\\u0001" + String.fromCharCode(34); actual === expected;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_json_stringify_does_not_escape_forward_slash() {
	result := run('JSON.stringify("a/b");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '"a/b"'
}

fn test_runtime_json_stringify_turns_non_finite_numbers_to_null() {
	result := run('JSON.stringify(NaN) + ":" + JSON.stringify([NaN, Infinity, -Infinity, 1]) + ":" + JSON.stringify({a: NaN, b: Infinity, c: -Infinity});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'null:[null,null,null,1]:{"a":null,"b":null,"c":null}'
}

fn test_runtime_json_stringify_turns_invalid_dates_to_null() {
	result := run('JSON.stringify(new Date("not a date")) + ":" + JSON.stringify(new Date(Infinity));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'null:null'
}

fn test_runtime_json_stringify_turns_array_undefined_to_null() {
	result := run('JSON.stringify([1, undefined, null]);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[1,null,null]'
}

fn test_runtime_json_stringify_handles_array_and_object_function_symbol_values() {
	result := run('var s = Symbol("x"); JSON.stringify([function () {}, s, undefined]) + ":" + JSON.stringify({f: function () {}, s: s, u: undefined, keep: 1});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[null,null,null]:{"keep":1}'
}

fn test_runtime_json_stringify_omits_undefined_object_fields() {
	result := run('JSON.stringify({a: undefined, b: 1});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"b":1}'
}

fn test_runtime_json_stringify_supports_replacer_array_and_space() {
	source := 'var nl = String.fromCharCode(10); var q = String.fromCharCode(34); var pretty = JSON.stringify({a: 1, b: [2]}, null, 2); var expected = "{" + nl + "  " + q + "a" + q + ": 1," + nl + "  " + q + "b" + q + ": [" + nl + "    2" + nl + "  ]" + nl + "}"; (pretty === expected) + ":" + JSON.stringify({a: 1, b: 2, c: 3}, ["c", "a", "c"]) + ":" + JSON.stringify({a: {a: 1, b: 2}, b: 3}, ["a"]);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:{"c":3,"a":1}:{"a":{"a":1}}'
}

fn test_runtime_json_stringify_root_undefined_returns_undefined() {
	result := run('JSON.stringify(undefined);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_json_raw_json_seed() {
	result := run('var raw = JSON.rawJSON("123"); JSON.stringify({a: raw, b: [JSON.rawJSON("true"), null]}) + ":" + raw.rawJSON + ":" + JSON.isRawJSON(raw) + ":" + JSON.isRawJSON({});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"a":123,"b":[true,null]}:123:true:false'
}

fn test_runtime_json_raw_json_rejects_composite_text() {
	result := run('JSON.rawJSON("[1]");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error == 'JSON.rawJSON requires primitive JSON text'
}

fn test_runtime_json_stringify_rejects_bigint_values() {
	result := run('JSON.stringify({n: BigInt(42), x: 1});', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('BigInt')
}

fn test_runtime_json_parse_invalid_input_fails_clearly() {
	result := run('JSON.parse("{bad}");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('JSON')
}

fn test_runtime_json_parse_rejects_invalid_number_grammar() {
	for source in ['01', '1.', '1e', '-'] {
		result := run('JSON.parse("${source}");', empty_dom(), strict_policy())
		assert !result.ok
		assert result.error.contains('JSON')
	}
}

fn test_runtime_json_parse_accepts_fraction_and_exponent_numbers() {
	result := run('var data = JSON.parse("[0,-0.5,1.25e2,3E-1]"); data[0] + ":" + data[1] + ":" + data[2] + ":" + data[3];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:-0.5:125:0.3'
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

fn test_runtime_object_assign_values_and_entries() {
	result := run('var target = {a: 1}; var result = Object.assign(target, {b: 2}, {a: 3}); var entries = Object.entries(result).map(pair => pair[0] + pair[1]).join("-"); target.a + ":" + target.b + ":" + Object.values(result).join(",") + ":" + entries;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2:3,2:a3-b2'
}

fn test_runtime_array_from_and_of() {
	result := run('Array.from("ab").join("-") + ":" + Array.from([1, 2]).join("-") + ":" + Array.of(1, "x", true).join("|");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:1-2:1|x|true'
}

fn test_runtime_string_modern_helpers() {
	result := run('"  VeloScript  ".trim().toLowerCase() + ":" + "veloscript".includes("script") + ":" + "veloscript".startsWith("velo") + ":" + "veloscript".endsWith("script") + ":" + "a,b,c".split(",").join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript:true:true:true:a-b-c'
}

fn test_runtime_array_iteration_predicate_helpers() {
	result := run('var a = [1, 2, 3, 4]; a.some(x => x > 3) + ":" + a.every(x => x > 0) + ":" + a.find(x => x > 2) + ":" + a.findIndex(x => x === 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:3:2'
}

fn test_runtime_array_flat_flattens_one_level() {
	result := run('[1, [2, 3], 4].flat().join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4'
}

fn test_runtime_array_concat_reverse_and_fill() {
	result := run('var a = [1, 2]; var b = a.concat([3, 4], 5); b.reverse(); var c = [0, 0, 0, 0]; c.fill(7, 1, 3); a.join("-") + ":" + b.join("-") + ":" + c.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:5-4-3-2-1:0-7-7-0'
}

fn test_runtime_symbol_is_concat_spreadable_seed() {
	result := run('var object = {"0": "x", "1": "y", length: 2}; Object.defineProperty(object, Symbol.isConcatSpreadable, {value: true}); var array = [1, 2]; Object.defineProperty(array, Symbol.isConcatSpreadable, {value: false}); var out = [0].concat(object, array); out.length + ":" + out[1] + ":" + out[2] + ":" + out[3][0] + ":" + Symbol.isConcatSpreadable.description;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:x:y:1:Symbol.isConcatSpreadable'
}

fn test_runtime_array_sort_default_and_comparator() {
	result := run('var words = ["b", "a", "c"]; var nums = [3, 1, 2]; words.sort().join("-") + ":" + nums.sort((a, b) => a - b).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b-c:1-2-3'
}
