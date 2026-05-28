module veloscript_core

fn test_runtime_array_join_uses_to_string_hint_for_separator_and_items() {
	source := 'var sep = { valueOf: function() { return "+"; }, toString: function() { return "*"; } }; var item = { valueOf: function() { return "+"; }, toString: function() { return "*"; } }; [0, 1, 2].join(sep) + ":" + [item].join() + ":" + [].join({ toString: function() { return "!"; } });'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0*1*2:*:'
}

fn test_runtime_array_join_propagates_to_string_errors_and_type_errors() {
	source := 'var thrown = ""; try { [0].join({ toString: function() { throw "boom"; } }); } catch (e) { thrown = e; } var type = ""; try { [0].join({ toString: function() { return {}; }, valueOf: function() { return {}; } }); } catch (e) { type = e.name; } thrown + ":" + type;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'boom:TypeError'
}

fn test_runtime_array_join_coerces_separator_before_reading_resizable_typed_array_items() {
	source := 'var grow = new ArrayBuffer(4, {maxByteLength: 8}); var growView = new Uint8Array(grow); var growResult = Array.prototype.join.call(growView, { toString: function() { grow.resize(6); return "."; } }); var shrink = new ArrayBuffer(4, {maxByteLength: 8}); var shrinkView = new Uint8Array(shrink); var shrinkResult = Array.prototype.join.call(shrinkView, { toString: function() { shrink.resize(2); return "."; } }); growResult + ":" + shrinkResult;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0.0.0.0:0.0..'
}
