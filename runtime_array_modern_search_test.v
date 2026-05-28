module veloscript_core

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

fn test_runtime_array_search_uses_reference_identity() {
	result := run('var o = {}; var p = {}; var inner = []; var alias = o; [o].includes(alias) + ":" + [o].includes(p) + ":" + [inner].includes([]) + ":" + [Symbol("x")].includes(Symbol("x"));',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:false:false'
}

fn test_runtime_array_includes_reads_live_values_after_length_getter() {
	source := 'var obj = {}; Object.defineProperty(obj, "length", { get: function() { Object.defineProperty(obj, "0", { get: function() { obj[1] = "ecma262"; obj[2] = "cake"; return "tc39"; } }); return 2; } }); var first = [].includes.call(obj, "tc39"); obj = {}; Object.defineProperty(obj, "length", { get: function() { Object.defineProperty(obj, "0", { get: function() { obj[1] = "ecma262"; obj[2] = "cake"; return "tc39"; } }); return 2; } }); var second = [].includes.call(obj, "ecma262"); first + ":" + second + ":" + obj[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:cake'
}

fn test_runtime_array_index_of_sparse_fields_and_holes() {
	result := run('var a = new Array(); a[100] = 1; a[99999] = ""; a[10] = {}; [,].indexOf(undefined) + ":" + a.indexOf(1) + ":" + a.indexOf("") + ":" + a.indexOf({});',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1:100:99999:-1'
}

fn test_runtime_array_index_of_large_array_like_indices() {
	source := 'var el = {}; var arrayLike = { length: Number.MAX_SAFE_INTEGER }; arrayLike[Number.MAX_SAFE_INTEGER - 1] = el; var a = new Array(0, 1); a[4294967294] = 2; a[4294967295] = 3; Array.prototype.indexOf.call(arrayLike, el, Number.MAX_SAFE_INTEGER - 3) + ":" + a.indexOf(2, 4294967290) + ":" + a.indexOf(3, 4294967290);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9007199254740990:4294967294:-1'
}

fn test_runtime_array_index_of_zero_length_skips_from_index_conversion() {
	source := 'var fromIndex = { valueOf: function() { throw new TypeError("bad"); } }; [].indexOf(2, fromIndex);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '-1'
}

fn test_runtime_array_index_of_own_setter_only_accessor_shadows_inherited_getter() {
	source := 'var proto = {}; Object.defineProperty(proto, "0", { get: function() { return 2; }, configurable: true }); function Con() {} Con.prototype = proto; var child = new Con(); child.length = 1; Object.defineProperty(child, "0", { set: function() {}, configurable: true }); Array.prototype.indexOf.call(child, undefined);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_array_last_index_of_honors_from_index_edges() {
	result := run('var a = [1, 2, 3, 2, 1]; a.lastIndexOf(2, 2) + ":" + a.lastIndexOf(2, -2) + ":" + a.lastIndexOf(1, -99) + ":" + a.lastIndexOf(1, Infinity) + ":" + a.lastIndexOf(1, Number("x")) + ":" + a.lastIndexOf(1, -Infinity);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3:-1:4:0:-1'
}

fn test_runtime_array_last_index_of_large_array_like_indices() {
	source := 'var el = {}; var arrayLike = { length: 4294967296 }; arrayLike[0] = el; arrayLike[4294967294] = el; arrayLike[4294967295] = el; Array.prototype.lastIndexOf.call(arrayLike, el) + ":" + Array.prototype.lastIndexOf.call(arrayLike, el, 4294967294) + ":" + Array.prototype.lastIndexOf.call(arrayLike, el, -2) + ":" + Array.prototype.lastIndexOf.call(arrayLike, {});'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4294967295:4294967294:4294967294:-1'
}

fn test_runtime_array_last_index_of_uses_reference_identity() {
	source := 'function Con() {} var child = new Con(); child.length = 2; child[1] = child; var f = function() {}; var g = function() {}; var argsResult = (function(a, b) { arguments[2] = function() {}; return Array.prototype.lastIndexOf.call(arguments, b) + ":" + Array.prototype.lastIndexOf.call(arguments, arguments[2]); })(0, f); Array.prototype.lastIndexOf.call(child, child) + ":" + Array.prototype.lastIndexOf.call({0: g, 1: f, length: 2}, g) + ":" + Array.prototype.lastIndexOf.call({0: g, 1: f, length: 2}, function() {}) + ":" + Array.prototype.lastIndexOf.call({0: globalThis, length: 1}, this) + ":" + [Object.prototype].lastIndexOf(Object.prototype) + ":" + argsResult;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:0:-1:0:0:1:-1'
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
