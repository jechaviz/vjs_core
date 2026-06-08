module veloscript_core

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

fn test_runtime_json_stringify_replacer_array_converts_number_keys() {
	source := 'var obj = {"0":0, "1":1, "-4":2, "0.3":3, "-Infinity":4, "NaN":5}; var replacer = [-0, 1, -4, 0.3, -Infinity, NaN]; JSON.stringify(obj, replacer) === JSON.stringify(obj);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_json_stringify_replacer_function_uses_spec_wrapper() {
	source := 'Object.defineProperty(Object.prototype, "", { set: function() { throw new Test262Error("setter"); }, configurable: true }); var value = {}; var wrapper; var text = JSON.stringify(value, function(key, value) { if (key === "") wrapper = this; return value; }); var desc = Object.getOwnPropertyDescriptor(wrapper, ""); delete Object.prototype[""]; (typeof wrapper) + ":" + (Object.getPrototypeOf(wrapper) === Object.prototype) + ":" + Object.isExtensible(wrapper) + ":" + Object.getOwnPropertyNames(wrapper).length + ":" + (desc.value === value) + ":" + desc.enumerable + ":" + desc.writable + ":" + desc.configurable + ":" + text;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:true:true:1:true:true:true:true:{}'
}

fn test_runtime_empty_string_data_property_is_enumerable_writable_configurable() {
	source := 'var o = {}; Object.defineProperty(o, "", { value: 1, writable: true, enumerable: true, configurable: true }); var seen = false; for (var x in o) { if (x === "") seen = true; } var direct = o.propertyIsEnumerable(""); var viaCall = Object.prototype.propertyIsEnumerable.call(o, ""); var uncurried = Function.prototype.call.bind(Object.prototype.propertyIsEnumerable); var viaBound = uncurried(o, ""); var writable = (o[""] = 2) === 2 && o[""] === 2; var configurable = delete o[""] && !Object.prototype.hasOwnProperty.call(o, ""); seen + ":" + direct + ":" + viaCall + ":" + viaBound + ":" + writable + ":" + configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:true:true'
}

fn test_runtime_json_stringify_replacer_function_sees_deleted_property() {
	source := 'var obj = { get a() { delete this.b; return 1; }, b: 2 }; var replacer = function(key, value) { if (key === "b") return "<replaced>"; return value; }; JSON.stringify(obj, replacer);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"a":1,"b":"<replaced>"}'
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
	result := run('var caught = ""; try { JSON.rawJSON("[1]"); } catch (e) { caught = e.name + ":" + (e instanceof SyntaxError); } caught;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'SyntaxError:true'
}

fn test_runtime_json_raw_json_rejects_invalid_text_and_symbol_input() {
	result := run('var names = []; for (var value of [undefined, {}, []]) { try { JSON.rawJSON(value); } catch (e) { names.push(e.name); } } try { JSON.rawJSON(Symbol("x")); } catch (e) { names.push(e.name); } names.join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'SyntaxError,SyntaxError,SyntaxError,TypeError'
}

fn test_runtime_json_stringify_rejects_bigint_values() {
	result := run('var caught = ""; try { JSON.stringify({n: BigInt(42), x: 1}); } catch (e) { caught = e.name + ":" + (e instanceof TypeError); } caught;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:true'
}
