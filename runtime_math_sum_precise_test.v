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
