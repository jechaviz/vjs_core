module veloscript_core

fn test_runtime_array_to_locale_string_invokes_element_methods() {
	result := run('var a = [{toLocaleString: function () { return this.x; }, x: "A"}, null, undefined, {toLocaleString: function () { return "B"; }}]; a.toLocaleString() + ":" + [1, [2, undefined], 3].toLocaleString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'A,,,B:1,2,,3'
}

fn test_runtime_array_flat_depth() {
	result := run('var a = [1, [2, [3, [4]]]]; var f1 = a.flat(); var f2 = a.flat(2); var f3 = a.flat(3); f1.join("-") + ":" + Array.isArray(f1[2]) + ":" + f2.join("-") + ":" + Array.isArray(f2[3]) + ":" + f3.join("-") + ":" + a.flat(0).join("|");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3,4:true:1-2-3-4:true:1-2-3-4:1|2,3,4'
}

fn test_runtime_array_flat_undefined_uses_default_depth() {
	result := run('var a = [1, [2]]; var u = a.flat(undefined); var x = a.flat("x"); u.join("-") + ":" + Array.isArray(u[1]) + ":" + Array.isArray(x[1]);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2:false:true'
}

fn test_runtime_array_flat_positive_infinity_flattens_all_depths() {
	result := run('[1, [2, [3, [4]]]].flat(Number.POSITIVE_INFINITY).join("-");', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2-3-4'
}

fn test_runtime_array_flat_depth_conversion_abrupts() {
	result := run('var caught = 0; try { [].flat(Symbol()); } catch (e) { if (e.name === "TypeError") caught++; } try { [].flat(Object.create(null)); } catch (e) { if (e.name === "TypeError") caught++; } caught;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2'
}

fn test_runtime_array_flat_nullish_receivers_throw_type_error() {
	result := run('var caught = 0; try { Array.prototype.flat.call(null); } catch (e) { if (e.name === "TypeError") caught++; } try { Array.prototype.flat.call(undefined); } catch (e) { if (e.name === "TypeError") caught++; } caught;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2'
}

fn test_runtime_multi_lexical_declaration_keeps_bindings_in_outer_scope() {
	result := run('const a = [], b = []; a.push("x"); b.push("y"); a[0] + ":" + b[0];',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'x:y'
}

fn test_runtime_array_flat_rejects_non_object_constructor() {
	result := run('var count = 0; for (var value of [null, 1, "x", true]) { var a = []; a.constructor = value; try { a.flat(); } catch (e) { if (e.name === "TypeError") count++; } } count;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4'
}

fn test_runtime_array_flat_rejects_non_extensible_species_target() {
	result := run('function C() { Object.preventExtensions(this); } var a = [1]; a.constructor = {}; a.constructor[Symbol.species] = C; try { a.flat(); "no"; } catch (e) { e.name; }',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_flat_map_does_not_flatten_array_like_or_typed_array() {
	result := run('var obj = { length: 1, 0: "a" }; var ta = new Int32Array(2); var arr = [obj, ta]; var out = arr.flatMap(x => x); (out[0] === obj) + ":" + (out[1] === ta) + ":" + out.length;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:2'
}

fn test_runtime_array_flat_map_array_like_typed_array_ignores_constructor_getter() {
	result := run('var ta = new Int32Array([1, 0, 42]); Object.defineProperty(ta, "constructor", { get: function() { throw "bad"; } }); var out = [].flatMap.call(ta, function(x) { return x; }); out.join("-") + ":" + (Object.getPrototypeOf(out) === Array.prototype) + ":" + (out instanceof Int32Array);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-0-42:true:false'
}

fn test_runtime_array_flat_map_observes_live_receiver_during_callbacks() {
	result := run('var grow = [0, 1, 2, 3]; var g = grow.flatMap(function(e) { grow[4] = 42; return e; }); var shrink = [0, 1, 2, 3]; var s = shrink.flatMap(function(e) { shrink.length = 3; return e; }); g.join("-") + ":" + s.join("-");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0-1-2-3:0-1-2'
}

fn test_runtime_array_flat_map_custom_species_object_has_no_length_property() {
	result := run('var a = [[42, 1], [42, 2]]; function C(len) { this.seed = len; } a.constructor = {}; a.constructor[Symbol.species] = C; var out = a.flatMap(function(x) { return x; }); out.seed + ":" + Object.prototype.hasOwnProperty.call(out, "length") + ":" + out[0] + ":" + out[3] + ":" + (out instanceof C);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:false:42:2:true'
}

fn test_runtime_array_flat_map_sparse_array_like_skips_absent_range() {
	result := run('var a = { length: 10001, 10000: 7 }; var out = [].flatMap.call(a, function(e) { return [39, e * 2]; }); out.join("-");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '39-14'
}

fn test_runtime_array_for_each_arguments_index_write_preserves_length() {
	result := run('var seen = ""; function f(a, b) { arguments[2] = 9; Array.prototype.forEach.call(arguments, function(v, i, o) { seen += o.length; }); return seen; } f(12, 11);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '22'
}

fn test_runtime_array_for_each_observes_live_indices_with_snapshot_length() {
	result := run('var added = 0; var arr = [1, 2, , 4, 5]; arr.forEach(function() { added++; arr[2] = 3; arr[5] = 6; }); var deleted = 0; var other = [1, 2, 3, 4, 5]; other.forEach(function() { if (deleted === 0) delete other[3]; deleted++; }); added + ":" + deleted;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:4'
}

fn test_runtime_array_iteration_snapshot_helpers() {
	result := run('var a = ["x", "y"]; Array.from(a.keys()).join("-") + ":" + Array.from(a.values()).join("-") + ":" + Array.from(a.entries()).map(pair => pair[0] + pair[1]).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1:x-y:0x-1y'
}

fn test_runtime_array_own_callable_property_uses_array_receiver() {
	result := run('var x = new Array(0, 1, 2); x.getClass = Object.prototype.toString; x.getClass();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[object Array]'
}

fn test_runtime_array_instances_have_standard_array_prototype() {
	result := run('Array.prototype.isPrototypeOf(Array()) + ":" + Array.prototype.isPrototypeOf(new Array()) + ":" + Array.prototype.isPrototypeOf([]) + ":" + Object.getPrototypeOf([]).push.name;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:push'
}

fn test_runtime_array_constructor_large_length_is_sparse() {
	source := 'var a = new Array(4294967295); a.length + ":" + a[0] + ":" + a[4294967294];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4294967295:undefined:undefined'
}

fn test_runtime_array_prototype_symbol_unscopables() {
	source := 'var u = Array.prototype[Symbol.unscopables]; Object.getPrototypeOf(u) + ":" + u.copyWithin + ":" + u.entries + ":" + u.values + ":" + u.findLast + ":" + u.findLastIndex + ":" + u.toReversed + ":" + u.toSorted + ":" + u.toSpliced + ":" + Object.hasOwn(u, "with") + ":" + Symbol.unscopables.description;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'null:true:true:true:true:true:true:true:true:false:Symbol.unscopables'
}

fn test_runtime_array_concat_call_spreads_array_like_receiver() {
	source := 'var obj = {length: "4", "1": "A", "3": "B"}; obj[Symbol.isConcatSpreadable] = true; var tail = ["C"]; var actual = Array.prototype.concat.call(obj, {length: 1, "0": "x"}, tail); actual.length + ":" + actual[0] + ":" + actual[1] + ":" + actual[3] + ":" + actual[4].length + ":" + actual[5];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:undefined:A:B:1:C'
}

fn test_runtime_array_concat_rejects_nonconstructor_species() {
	source := 'var a = []; a.constructor = {}; a.constructor[Symbol.species] = parseInt; var name = ""; try { a.concat(); } catch (e) { name = e.name; } name;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}
