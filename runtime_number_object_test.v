module veloscript_core

fn test_runtime_number_constructor_default_zero() {
	source := 'var object = new Number(); delete Number.prototype.toString; [typeof Number(), Number(), object.valueOf(), object.toString()].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'number:0:0:[object Number]'
}

fn test_runtime_number_constructor_reflect_constructible() {
	source := 'var ok = true; try { Reflect.construct(function(){}, [], Number); } catch (e) { ok = false; } var boxed = Reflect.construct(Number, [7], Number); ok + ":" + (boxed instanceof Number) + ":" + boxed.valueOf();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:7'
}

fn test_runtime_number_constructor_alias_constructs_boxed_number() {
	source := 'var N = Number; var boxed = new N("7"); (boxed instanceof Number) + ":" + boxed.valueOf();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:7'
}

fn test_runtime_number_constructor_rejects_symbol_values() {
	source := 'var call = ""; var construct = ""; try { Number(Symbol("x")); } catch (e) { call = e.name; } try { new Number(Symbol("x")); } catch (e) { construct = e.name; } call + ":" + construct;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_number_constructor_propagates_to_number_abrupt_completion() {
	source := 'function MyError(){} var value = { valueOf: function(){ throw new MyError(); } }; var call = false; var construct = false; try { Number(value); } catch (e) { call = e instanceof MyError; } try { new Number(value); } catch (e) { construct = e instanceof MyError; } call + ":" + construct;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_number_static_aliases_and_prototype_value() {
	source := 'var same = Number.parseFloat === parseFloat && Number.parseInt === parseInt; var proto = Number.prototype; delete Number.prototype.toString; same + ":" + (proto == 0) + ":" + proto.valueOf() + ":" + proto.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:0:[object Number]'
}

fn test_runtime_number_to_exponential_canonical_edges() {
	source := 'var range = ""; try { (3).toExponential(-1); } catch (e) { range = e.name; } [(Infinity).toExponential(1000), NaN.toExponential(Infinity), (123.456).toExponential(3), range].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Infinity:NaN:1.235e+2:RangeError'
}

fn test_runtime_number_format_digits_to_integer_or_infinity() {
	source := 'var fixedRange = ""; try { (3).toFixed(101); } catch (e) { fixedRange = e.name; } var nanRange = ""; try { (new Number("a")).toFixed(Infinity); } catch (e) { nanRange = e.name; } [fixedRange, (123.456).toExponential(NaN), (new Number(1)).toFixed("some string"), (3).toFixed(-0.1), (3).toFixed(100).length, nanRange].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:1e+2:1:3:102:RangeError'
}

fn test_runtime_number_to_fixed_exact_integer_text() {
	source := '(1000000000000000128).toString() + ":" + (1000000000000000128).toFixed(0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1000000000000000100:1000000000000000128'
}

fn test_runtime_number_to_string_thresholds() {
	source := '[(1000000000000000128).toString(), (1e21).toString(), (0.000001).toString(), (0.0000001).toString()].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1000000000000000100:1e+21:0.000001:1e-7'
}

fn test_runtime_number_to_precision_canonical_edges() {
	source := 'var low = ""; var high = ""; try { (3).toPrecision(-10); } catch (e) { low = e.name; } try { (3).toPrecision(101); } catch (e) { high = e.name; } [(Infinity).toPrecision(1000), NaN.toPrecision(Infinity), (10).toPrecision(1), (100).toPrecision(2), (1.2345e27).toPrecision(18), (0.000000000000000000001).toPrecision(16), low, high].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Infinity:NaN:1e+1:1.0e+2:1.23449999999999996e+27:9.999999999999999e-22:RangeError:RangeError'
}

fn test_runtime_number_to_string_radix_canonical_range() {
	source := 'var low = ""; var high = ""; var zero = ""; try { (3).toString(1); } catch (e) { low = e.name; } try { (3).toString(37); } catch (e) { high = e.name; } try { (3).toString(null); } catch (e) { zero = e.name; } [(31).toString(15.9), (31).toString("16"), low, high, zero].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '21:1f:RangeError:RangeError:RangeError'
}
