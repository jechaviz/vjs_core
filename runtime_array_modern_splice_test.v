module veloscript_core

fn test_runtime_array_find_visits_holes_as_undefined() {
	source := 'var seen = []; var result = [, 1].find(function(value, index) { seen.push(String(value) + ":" + index); return index === 0; }); String(result) + "|" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined|undefined:0'
}

fn test_runtime_array_concat_typed_array_spreadability() {
	source := 'var ta = new Uint8Array([1, 2]); var first = [].concat(ta, ta); ta[Symbol.isConcatSpreadable] = true; var second = [].concat(ta); var fake = new Uint8Array(1); Object.defineProperty(fake, "length", { value: 3 }); fake[Symbol.isConcatSpreadable] = true; var third = [].concat(fake); first.length + ":" + (first[0] === ta) + ":" + second.join("-") + ":" + third.length + ":" + third[0] + ":" + third[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:true:1-2:3:0:undefined'
}

fn test_runtime_function_declaration_does_not_reset_preassigned_prototype() {
	source := 'foo.prototype = {x: 7}; function foo() {} var f = new foo(); f.x;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_array_splice_removes_and_inserts() {
	result := run('var a = [1, 2, 3, 4]; var removed = a.splice(1, 2, "x", "y"); removed.join("-") + ":" + a.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3:1-x-y-4'
}

fn test_runtime_array_splice_negative_start_and_omitted_delete_count() {
	result := run('var a = [1, 2, 3, 4]; var removed = a.splice(-2); removed.join("-") + ":" + a.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-4:1-2'
}

fn test_runtime_array_join_and_to_string_nullish_slots() {
	result := run('[1, null, undefined, 4].join("|") + ":" + [1, [2, null], 3].toString() + ":" + [1, 2].join(undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1|||4:1,2,,3:1,2'
}
