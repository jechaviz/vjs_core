module veloscript_core

fn test_runtime_number_parse_methods_use_to_string_conversion() {
	source := 'var calls = 0; var intValue = { toString: function() { calls++; return "42px"; } }; var floatValue = { toString: function() { calls++; return "3.5x"; } }; var parse = Number.parseInt; var parseFloat = Number.parseFloat; var symbol = ""; try { Number.parseInt(Symbol("x")); } catch (e) { symbol = e.name; } parse(intValue, 10) + ":" + parseFloat(floatValue) + ":" + calls + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:3.5:2:TypeError'
}

fn test_runtime_parse_int_radix_uses_to_number_conversion() {
	source := 'var calls = 0; var radix = { valueOf: function() { calls++; return 16; } }; var symbol = ""; try { parseInt("10", Symbol("r")); } catch (e) { symbol = e.name; } parseInt("10", radix) + ":" + Number.parseInt("11", radix) + ":" + calls + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '16:17:2:TypeError'
}
