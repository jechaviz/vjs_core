module veloscript_core

fn test_runtime_math_sum_precise_is_lazy_static_function() {
	result := run('var f = Math.sumPrecise; typeof f + ":" + f.length + ":" + Object.getOwnPropertyNames(Math).includes("sumPrecise") + ":" + f([1, 2, 3]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:1:true:6'
}

fn test_runtime_math_sum_precise_preserves_precision_and_signed_zero() {
	source := 'var precise = Math.sumPrecise([1e100, 1, -1e100]); var empty = Object.is(Math.sumPrecise([]), -0); var negatives = Object.is(Math.sumPrecise([-0, -0]), -0); var mixed = Object.is(Math.sumPrecise([-0, 0]), 0); precise + ":" + empty + ":" + negatives + ":" + mixed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true:true:true'
}

fn test_runtime_math_sum_precise_handles_nan_and_infinities() {
	source := 'String(Math.sumPrecise([Infinity, -Infinity])) + ":" + String(Math.sumPrecise([Infinity, 1])) + ":" + String(Math.sumPrecise([-Infinity, -1])) + ":" + String(Math.sumPrecise([NaN, Infinity]));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:Infinity:-Infinity:NaN'
}

fn test_runtime_math_sum_precise_uses_exact_finite_accumulator() {
	source := 'String(Math.sumPrecise([1e308, 1e308, 0.1, 0.1, 1e30, 0.1, -1e30, -1e308, -1e308])) + ":" + String(Math.sumPrecise([8.98846567431158e+307, 8.988465674311579e+307, -1.7976931348623157e+308])) + ":" + String(Math.sumPrecise([-5.630637621603525e+255, 9.565271205476345e+307, 2.9937604643020797e+292])) + ":" + String(Math.sumPrecise([0.31150493246968836, -8.988465674311582e+307, -8.98846567431158e+307])) + ":" + String(Math.sumPrecise([8.98846567431158e+307, 8.98846567431158e+307]));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0.30000000000000004:9.9792015476736e+291:9.565271205476347e+307:-Infinity:Infinity'
}

fn test_runtime_math_sum_precise_rejects_non_numbers_and_closes_iterator() {
	source := 'var closed = 0; var iter = { [Symbol.iterator]() { return this; }, next() { return { value: "1", done: false }; }, return() { closed++; return {}; } }; var caught = ""; try { Math.sumPrecise(iter); } catch (e) { caught = e.name; } caught + ":" + closed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_math_sum_precise_requires_iterable_number_items() {
	source := 'var out = []; try { Math.sumPrecise([1, "2"]); } catch (e) { out.push(e.name); } try { Math.sumPrecise({ length: 1, 0: 1 }); } catch (e) { out.push(e.name); } try { Math.sumPrecise(null); } catch (e) { out.push(e.name); } out.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:TypeError:TypeError'
}
