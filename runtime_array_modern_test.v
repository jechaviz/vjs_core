module veloscript_core

fn test_runtime_array_at_supports_negative_indexes() {
	result := run('[10, 20, 30].at(-1) + ":" + [10].at(2);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '30:undefined'
}

fn test_runtime_array_at_coerces_index_and_rejects_symbol() {
	result := run('var calls = 0; var index = { valueOf: function () { calls += 1; return 1; } }; var a = [0, 1, 2]; var caught = ""; try { a.at(Symbol()); } catch (e) { caught = e.name; } a.at(index) + ":" + calls + ":" + caught;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:TypeError'
}

fn test_runtime_array_flat_map_maps_and_flattens_one_level() {
	result := run('[1, 2, 3].flatMap(x => [x, x * 2]).join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-2-4-3-6'
}

fn test_runtime_array_from_mapper_and_this_arg() {
	result := run('var ctx = {base: 10}; var out = Array.from([1, 2, 3], function (value, index) { return this.base + value + index; }, ctx); out.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11-13-15'
}

fn test_runtime_array_from_array_like_object_seed() {
	result := run('var base = {"0": "v", "1": "s", length: 2}; var mapped = Array.from({"0": 2, length: 1}, function (value, index) { return value * 3 + index; }); var sparse = Array.from({"1": "x", length: 3}); Array.from(base).join("") + ":" + mapped[0] + ":" + sparse.length + ":" + (sparse[0] === undefined) + ":" + sparse[1];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'vs:6:3:true:x'
}

fn test_runtime_array_callback_helpers_bind_this_arg() {
	result := run('var ctx = {base: 10, min: 3, hit: 2}; var each = ""; var mapped = [1, 2].map(function (value, index, array) { return this.base + value + index + array.length; }, ctx).join("-"); var flat = [1, 2].flatMap(function (value) { return [this.base + value]; }, ctx).join("-"); var filtered = [1, 3, 4].filter(function (value) { return value >= this.min; }, ctx).join("-"); [1, 2].forEach(function (value, index) { each += this.base + value + index + "|"; }, ctx); var some = [1, 2, 3].some(function (value) { return value === this.hit; }, ctx); var every = [11, 12].every(function (value) { return value > this.base; }, ctx); var found = [1, 2, 3].find(function (value) { return value === this.hit; }, ctx); var foundIndex = [1, 2, 3].findIndex(function (value) { return value === this.hit; }, ctx); var foundLast = [1, 2, 3, 2].findLast(function (value) { return value === this.hit; }, ctx); var foundLastIndex = [1, 2, 3, 2].findLastIndex(function (value) { return value === this.hit; }, ctx); mapped + ":" + flat + ":" + filtered + ":" + each + ":" + some + ":" + every + ":" + found + ":" + foundIndex + ":" + foundLast + ":" + foundLastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '13-15:11-12:3-4:11|13|:true:true:2:1:2:3'
}

fn test_runtime_array_callbacks_accept_native_functions_seed() {
	result := run('[1, 2.5, 3].filter(Number.isInteger).join("-") + ":" + [1, 2, 3].map(String).join("") + ":" + [1, 2].reduce(Number.isInteger) + ":" + [1, 2].reduceRight(Number.isInteger);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3:123:true:true'
}

fn test_runtime_array_from_detached_mapper() {
	result := run('var from = Array.from; from("ab", function (value, index) { return value + index; }).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a0-b1'
}

fn test_runtime_array_from_call_uses_custom_constructor() {
	source := 'var thisVal; var args; var C = function() { thisVal = this; args = arguments; }; var result = Array.from.call(C, [1, 2]); (result instanceof C) + ":" + (result.constructor === C) + ":" + (thisVal === result) + ":" + args.length + ":" + result[0] + ":" + result.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2'
}

fn test_runtime_array_from_call_uses_object_constructor() {
	result := run('var result = Array.from.call(Object, []); result.constructor === Object;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_from_call_forwards_array_like_length_to_constructor() {
	source := 'function C() { this.args = arguments; } var result = Array.from.call(C, {length: 42}); result.args.length + ":" + result.args[0] + ":" + (result instanceof C) + ":" + result.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:42:true:42'
}

fn test_runtime_array_of_call_uses_custom_constructor() {
	source := 'function Coop() {} var coop = Array.of.call(Coop, "Mike", "Rick", "Leo"); coop.length + ":" + coop[0] + ":" + coop[2] + ":" + (coop instanceof Coop);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:Mike:Leo:true'
}

fn test_runtime_array_from_async_resolves_sync_iterable() {
	result := run('var out = ""; Array.fromAsync([1, 2, 3], function (value, index) { return this.base + value + index; }, {base: 10}).then(values => { out = values.join("-"); }); out + ":" + typeof Array.fromAsync + ":" + Object.getOwnPropertyNames(Array).includes("fromAsync");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11-13-15:function:true'
}

fn test_runtime_array_from_async_awaits_values_and_mapper() {
	result := run('var out = ""; Array.fromAsync([Promise.resolve(1), 2], value => Promise.resolve(value + 1)).then(values => { out = values.join("-"); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3'
}

fn test_runtime_array_from_async_rejects_source_rejection() {
	result := run('var out = ""; Array.fromAsync([Promise.reject("bad")]).catch(err => { out = err; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}

fn test_runtime_array_find_last_helpers_scan_from_end() {
	result := run('var a = [1, 2, 3, 4]; a.findLast(x => x < 4) + ":" + a.findLastIndex(x => x < 4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2'
}

fn test_runtime_array_find_last_helpers_empty_and_no_match_edges() {
	result := run('var none = [1, 2].findLast(x => x > 9); var noneIndex = [1, 2].findLastIndex(x => x > 9); var empty = [].findLast(x => true); var emptyIndex = [].findLastIndex(x => true); none + ":" + noneIndex + ":" + empty + ":" + emptyIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:-1:undefined:-1'
}

fn test_runtime_array_includes_uses_same_value_zero() {
	result := run('[Number("x")].includes(Number("x")) + ":" + [0].includes(-0) + ":" + [1].includes("1");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_array_includes_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2]; a.includes(2, 2) + ":" + a.includes(2, -2) + ":" + a.includes(1, -99) + ":" + a.includes(1, Infinity) + ":" + a.includes(1, Number("x")) + ":" + a.includes(2, "2");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:false:true:true'
}

fn test_runtime_array_index_of_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2]; a.indexOf(2, 2) + ":" + a.indexOf(2, -2) + ":" + a.indexOf(1, -99) + ":" + a.indexOf(1, Infinity) + ":" + a.indexOf(1, Number("x")) + ":" + a.indexOf(Number("x"));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:3:0:-1:0:-1'
}

fn test_runtime_array_last_index_of_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2, 1]; a.lastIndexOf(2, 2) + ":" + a.lastIndexOf(2, -2) + ":" + a.lastIndexOf(1, -99) + ":" + a.lastIndexOf(1, Infinity) + ":" + a.lastIndexOf(1, Number("x")) + ":" + a.lastIndexOf(1, -Infinity);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3:-1:4:0:-1'
}

fn test_runtime_array_copy_helpers_do_not_mutate_receiver() {
	result := run('var a = [3, 1, 2]; var sorted = a.toSorted((x, y) => x - y); var reversed = a.toReversed(); a.join("-") + ":" + sorted.join("-") + ":" + reversed.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3-1-2:1-2-3:2-1-3'
}

fn test_runtime_array_default_sort_places_undefined_last() {
	result := run('var a = ["z", undefined, "a"]; var sorted = a.toSorted(); var b = ["z", undefined, "a"]; b.sort(); sorted.join("|") + ":" + (sorted[2] === undefined) + ":" + a.join("|") + ":" + b.join("|") + ":" + (b[2] === undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a|z|:true:z||a:a|z|:true'
}

fn test_runtime_array_default_sort_uses_array_to_string_key() {
	result := run('var sorted = [[undefined], ["b"], ["a"]].toSorted(); String(sorted[0][0]) + ":" + sorted[1][0] + ":" + sorted[2][0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:a:b'
}

fn test_runtime_array_to_spliced_returns_copy() {
	result := run('var a = [1, 2, 3, 4]; var b = a.toSpliced(1, 2, "x", "y"); var c = a.toSpliced(1); var d = ["a", "b", "c"].toSpliced(-1, 1, "z"); a.join("-") + ":" + b.join("-") + ":" + c.join("-") + ":" + d.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4:1-x-y-4:1:abz'
}

fn test_runtime_array_with_returns_copy() {
	result := run('var a = ["a", "b", "c"]; var b = a.with(-1, "z"); a.join("") + ":" + b.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'abc:abz'
}

fn test_runtime_array_reduce_right_and_last_index_of() {
	result := run('var a = ["a", "b", "a"]; a.reduceRight((out, x, i) => out + x + i, "") + ":" + a.lastIndexOf("a") + ":" + a.lastIndexOf("a", -2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a2b1a0:2:0'
}

fn test_runtime_array_reduce_empty_with_initial_value_returns_seed() {
	result := run('var calls = 0; var left = [].reduce((out, x) => { calls += 1; return x; }, "left"); var right = [].reduceRight((out, x) => { calls += 1; return x; }, "right"); left + ":" + right + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'left:right:0'
}

fn test_runtime_array_copy_within_mutates_receiver() {
	result := run('var a = [1, 2, 3, 4]; var b = a.copyWithin(1, 2); a.join("-") + ":" + (a === b);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3-4-4:true'
}

fn test_runtime_array_copy_within_literal_receiver_clamps_end() {
	source := '[0, 1, 2, 3].copyWithin(0, 1, 6).join("-") + ":" + [0, 1, 2, 3].copyWithin(0, 1, Infinity).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-3:1-2-3-3'
}

fn test_runtime_array_copy_within_detached_call_returns_updated_array() {
	source := 'Array.prototype.copyWithin.call([0, 1, 2, 3], 0, 1, 6).join("-") + ":" + Array.prototype.copyWithin.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-3:2'
}

fn test_runtime_array_modern_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var names = ["at", "indexOf", "lastIndexOf", "keys", "values", "entries", "toReversed", "toSorted", "toSpliced", "with"]; var readable = names.every(n => typeof p[n] === "function"); var a = [3, 1, 2]; readable + ":" + p.toReversed.call(a).join("-") + ":" + p.toSorted.call(a).join("-") + ":" + p.with.call(a, 1, 9).join("-") + ":" + p.toSpliced.call(a, 1, 1, 8).join("-") + ":" + p.at.call(a, -1) + ":" + p.indexOf.call(a, 1) + ":" + p.lastIndexOf.call([1, 2, 1], 1) + ":" + p.keys.call(["x", "y"])[1] + ":" + p.values.call(["x", "y"])[0] + ":" + p.entries.call(["x"])[0][1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2-1-3:1-2-3:3-9-2:3-8-2:2:1:2:1:x:x'
}

fn test_runtime_array_reduce_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: "a", 2: "c", length: 3}; var left = p.reduce.call(obj, (out, value, index, self) => out + value + index + (self === obj), ""); var right = p.reduceRight.call(obj, (out, value, index) => out + value + index, ""); var seeded = p.reduce.call([], (out, value) => value, "seed"); typeof p.reduce + ":" + typeof p.reduceRight + ":" + left + ":" + right + ":" + seeded;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:a0truec2true:c2a0:seed'
}

fn test_runtime_array_copying_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: "a", 1: ["b", ["c"]], 2: "d", length: 3}; var sliced = p.slice.call(obj, -2, 3); var flat1 = p.flat.call(obj); var flat2 = p.flat.call(obj, 2); typeof p.slice + ":" + typeof p.flat + ":" + sliced[0][0] + sliced[1] + ":" + flat1.join("-") + ":" + Array.isArray(flat1[2]) + ":" + flat2.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:bd:a-b-c-d:true:a-b-c-d'
}

fn test_runtime_array_flat_map_prototype_method_is_detachable() {
	source := 'var p = Array.prototype; var obj = {0: 1, 2: 3, length: 3}; var ctx = {base: 10}; var out = p.flatMap.call(obj, function (value, index, self) { return [this.base + value, index + (self === obj ? 100 : 0)]; }, ctx); typeof p.flatMap + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:11-100-13-102'
}

fn test_runtime_array_string_and_iterator_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var obj = {0: 1, 1: null, 2: undefined, 3: {toLocaleString: function () { return "L"; }}, length: 4}; var iter = p[Symbol.iterator].call(["x", "y"]); typeof p.toString + ":" + typeof p.toLocaleString + ":" + typeof p[Symbol.iterator] + ":" + p.toString.call(obj) + ":" + p.toLocaleString.call(obj) + ":" + iter[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:1,,,[object Object]:1,,,L:y'
}

fn test_runtime_array_copy_within_nullish_receiver_throws_type_error() {
	source := 'var out = ""; try { Array.prototype.copyWithin.call(undefined, 0, 0); } catch (e) { out = e.name; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_every_call_accepts_json_array_like() {
	source := 'function callbackfn(val, idx, obj) { return ("[object JSON]" !== Object.prototype.toString.call(obj)); } JSON.length = 1; JSON[0] = 1; Array.prototype.every.call(JSON, callbackfn);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_noncallable_callback_throws_type_error() {
	source := 'var out = ""; try { new Array(10).every(true); } catch (e) { out = e.name; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_every_skips_deleted_prototype_hole() {
	source := 'var accessed = false; function callbackfn(val, idx, obj) { accessed = true; return idx !== 1; } var arr = [0, , 2]; Object.defineProperty(arr, "0", { get: function() { delete Array.prototype[1]; return 0; }, configurable: true }); Array.prototype[1] = 1; arr.every(callbackfn) + ":" + accessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_every_call_visits_inherited_accessor() {
	source := 'function callbackfn(val, idx, obj) { if (idx === 1) { return val !== 11; } return true; } var proto = {}; Object.defineProperty(proto, "1", { get: function() { return 11; }, configurable: true }); var Con = function() {}; Con.prototype = proto; var child = new Con(); child.length = 20; Array.prototype.every.call(child, callbackfn);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false'
}

fn test_runtime_array_every_inherited_from_array_prototype_uses_child_length() {
	source := 'foo.prototype = new Array(1, 2, 3); function foo() {} var f = new foo(); f.length = "0"; function cb() {} f.every(cb);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_fill_call_near_max_safe_integer_object() {
	source := 'var value = {}; var startIndex = Number.MAX_SAFE_INTEGER - 3; var arrayLike = { length: Number.MAX_SAFE_INTEGER }; Array.prototype.fill.call(arrayLike, value, startIndex, startIndex + 3); (arrayLike[startIndex] === value) + ":" + (arrayLike[startIndex + 1] === value) + ":" + (arrayLike[startIndex + 2] === value);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_array_filter_call_accepts_json_array_like() {
	source := 'function callbackfn(val, idx, obj) { return "[object JSON]" === Object.prototype.toString.call(JSON); } JSON.length = 1; JSON[0] = 1; var newArr = Array.prototype.filter.call(JSON, callbackfn); newArr[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_array_filter_reads_length_before_callback_validation() {
	source := 'var obj = {}; var lengthAccessed = false; var loopAccessed = false; Object.defineProperty(obj, "length", { get: function() { lengthAccessed = true; return 20; }, configurable: true }); Object.defineProperty(obj, "0", { get: function() { loopAccessed = true; return 10; }, configurable: true }); var name = ""; try { Array.prototype.filter.call(obj); } catch (e) { name = e.name; } name + ":" + lengthAccessed + ":" + loopAccessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:true:false'
}

fn test_runtime_array_filter_proxy_array_uses_species_constructor() {
	source := 'var array = []; var proxy = new Proxy(new Proxy(array, {}), {}); var Ctor = function() {}; array.constructor = function() {}; array.constructor[Symbol.species] = Ctor; var result = Array.prototype.filter.call(proxy, function() {}); Object.getPrototypeOf(result) === Ctor.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_find_index_call_accepts_typed_array_like_receiver() {
	source := 'var sample = new Uint8Array([0, 2, 4]); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index, array) { seen.push(value + ":" + index + ":" + (array === sample)); return value === 4; }); result + "|" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2|0:0:true,2:1:true,4:2:true'
}

fn test_runtime_array_find_index_tracks_resized_typed_array_buffer() {
	source := 'var TA = Uint8Array; var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new TA(buffer); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index) { if (index === 0) buffer.resize(2); seen.push(String(value)); return false; }); result + "|" + seen.join(",") + "|" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-1|0,0,undefined|2'
}

fn test_runtime_array_find_index_resized_buffer_across_typed_array_ctors() {
	source := 'var ctors = [Float64Array, Float32Array, Float16Array, Int32Array, Int16Array, Int8Array, Uint32Array, Uint16Array, Uint8Array, Uint8ClampedArray]; var total = 0; for (var TA of ctors) { var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); var seen = []; var result = Array.prototype.findIndex.call(sample, function(value, index) { if (index === 0) buffer.resize(BPE * 2); seen.push(String(value)); return false; }); total += (result === -1 && seen.join(",") === "0,0,undefined" && sample.length === 2) ? 1 : 0; } total;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_array_find_index_resized_buffer_compare_arrays() {
	source := 'function same(a, b) { return a === b || (a !== a && b !== b); } function compareArray(a, b) { if (a.length !== b.length) return false; for (var i = 0; i < a.length; i++) { if (!same(a[i], b[i])) return false; } return true; } var ctors = [Float64Array, Float32Array, Float16Array, Int32Array, Int16Array, Int8Array, Uint32Array, Uint16Array, Uint8Array, Uint8ClampedArray]; var total = 0; for (var TA of ctors) { var BPE = TA.BYTES_PER_ELEMENT; var buffer = new ArrayBuffer(BPE * 3, {maxByteLength: BPE * 4}); var sample = new TA(buffer); var finalElement, expectedElements, expectedIndices, expectedArrays; var elements = []; var indices = []; var arrays = []; var result = Array.prototype.findIndex.call(sample, function(element, index, array) { if (elements.length === 0) { buffer.resize(2 * BPE); finalElement = undefined; expectedElements = [0, 0]; expectedIndices = [0, 1]; expectedArrays = [sample, sample]; } elements.push(element); indices.push(index); arrays.push(array); return false; }); var first = compareArray(elements, [0, 0, finalElement]) && compareArray(indices, [0, 1, 2]) && compareArray(arrays, [sample, sample, sample]) && result === -1; elements = []; indices = []; arrays = []; result = Array.prototype.findIndex.call(sample, function(element, index, array) { if (elements.length === 0) buffer.resize(4 * BPE); elements.push(element); indices.push(index); arrays.push(array); return false; }); var second = compareArray(elements, expectedElements) && compareArray(indices, expectedIndices) && compareArray(arrays, expectedArrays) && result === -1; total += first && second ? 1 : 0; } total;'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 8192
		max_steps:        20000
	})
	assert result.ok
	assert result.value.display() == '10'
}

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
	result := run('Array.prototype.isPrototypeOf(new Array()) + ":" + Array.prototype.isPrototypeOf([]) + ":" + Object.getPrototypeOf([]).push.name;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:push'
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

fn test_runtime_array_nonnumeric_index_keys_are_object_properties() {
	result := run('var x = []; x[null] = 0; var y = []; y[undefined] = 1; x[0] + ":" + x["null"] + ":" + y[0] + ":" + y["undefined"];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:0:undefined:1'
}

fn test_runtime_array_boolean_object_keys_are_not_indices() {
	result := run('var x = []; x[new Boolean(true)] = 1; x[new Boolean(false)] = 0; x[1] + ":" + x["true"] + ":" + x[0] + ":" + x["false"];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:1:undefined:0'
}

fn test_runtime_array_number_object_keys_use_array_indices() {
	result := run('var x = []; x[new Number(0)] = 0; x[new Number(1)] = 1; x[new Number(1.1)] = 2; x[0] + ":" + x[1] + ":" + x["1.1"] + ":" + x.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:1:2:2'
}

fn test_runtime_array_string_object_keys_use_array_indices() {
	result := run('var x = []; x[new String("0")] = 0; x[new String("1")] = 1; x[new String("1.1")] = 2; x[0] + ":" + x[1] + ":" + x["1.1"] + ":" + x.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:1:2:2'
}

fn test_runtime_array_length_assignment_validates_and_truncates() {
	source := 'var name = ""; try { [].length = 4294967296; } catch (e) { name = e.name; } var a = [1, 2, 3]; a.length = 1; name + ":" + a.length + ":" + a[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'RangeError:1:undefined'
}

fn test_runtime_array_prototype_index_and_sparse_length_growth() {
	source := 'Array.prototype[2] = 2; var x = [0, 1]; x.length = 3; var own = x.hasOwnProperty("2"); x.length = 2; own + ":" + x[2] + ":" + x.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:2:2'
}
