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
