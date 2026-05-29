module veloscript_core

fn test_runtime_string_coercion_uses_symbol_to_primitive() {
	source := 'var log = ""; var obj = { toString() { log += "toString"; return "bad"; }, valueOf() { log += "valueOf"; return "bad"; }, [Symbol.toPrimitive]() { log += "primitive"; return "%41"; } }; unescape(obj) + ":" + log + ":" + Symbol.toPrimitive.description;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'A:primitive:Symbol.toPrimitive'
}

fn test_runtime_string_coercion_uses_to_string_before_value_of() {
	source := 'var log = ""; var obj = { toString() { log += "toString"; return "%42"; }, valueOf() { log += "valueOf"; return "%43"; } }; unescape(obj) + ":" + log;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'B:toString'
}

fn test_runtime_string_coercion_rejects_object_or_symbol_primitive() {
	source := 'var a = ""; try { unescape({ toString() { return {}; }, valueOf() { return {}; } }); } catch (e) { a = e.name; } var b = ""; try { unescape(Symbol("x")); } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_to_primitive_rejects_non_callable_symbol_hook() {
	source := 'var caught = ""; try { Number({ [Symbol.toPrimitive]: 1, valueOf() { return 7; } }); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_to_primitive_unboxes_symbol_objects() {
	source := 'var caught = ""; try { Number(Object(Symbol("x"))); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_index_property_key_coercion_uses_string_hint() {
	source := 'var a = []; var inherited = { valueOf: function() { return 1; } }; a[inherited] = 5; var key = { valueOf: function() { return 1; }, toString: function() { return 0; } }; a[key] = 7; a["[object Object]"] + ":" + a[0] + ":" + a[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:7:undefined'
}
