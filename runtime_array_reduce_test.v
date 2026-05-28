module veloscript_core

fn test_runtime_array_reduce_boxes_primitive_receiver() {
	source := 'Boolean.prototype[0] = true; Boolean.prototype.length = 1; Array.prototype.reduce.call(false, function(prev, value, index, object) { return object instanceof Boolean; }, 1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_reduce_reads_length_before_callback_validation() {
	source := 'var obj = {0: 11, 1: 12}; var accessed = false; Object.defineProperty(obj, "length", { get: function() { accessed = true; return 2; }, configurable: true }); try { Array.prototype.reduce.call(obj, null); } catch (e) {} accessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_reduce_sparse_high_index_with_initial_value() {
	source := 'var src = [0, 1, true, null, new Object(), "five"]; src[999999] = -6.6; var seen = []; var out = src.reduce(function(acc, value, index, object) { seen.push(index); return acc + (object[index] === value ? 1 : 0); }, 0); out + ":" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '7:0,1,2,3,4,5,999999'
}

fn test_runtime_array_reduce_uses_inherited_array_like_properties() {
	source := 'foo.prototype = [1, 2, 3, 4]; function foo() {} var f = new foo(); f.reduce(function(prev, value) { return prev + value; }, -1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '9'
}

fn test_runtime_array_reduce_skips_deleted_hole_without_prototype_match() {
	source := 'function callbackfn(prev, value) { delete arr[3]; delete arr[4]; return prev + value; } Array.prototype[4] = 5; var arr = ["1", 2, 3, 4, 5]; var result = arr.reduce(callbackfn); delete Array.prototype[4]; result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '1235'
}

fn test_runtime_array_reduce_uses_own_accessor_seed_on_hole() {
	source := 'var arr = [, 1, 2]; Object.defineProperty(arr, "0", { get: function() { return 0; }, configurable: true }); var seen = []; arr.reduce(function(prev, value, index) { seen.push(prev + ":" + value + ":" + index); return prev; }); seen[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '0:1:1'
}

fn test_runtime_array_reduce_visits_accessor_added_during_seed_get() {
	source := 'var arr = [0, , 2]; Object.defineProperty(arr, "0", { get: function() { Object.defineProperty(arr, "1", { get: function() { return 1; }, configurable: true }); return 0; }, configurable: true }); var seen = ""; arr.reduce(function(prev, value, index) { if (index === 1) seen = value; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '1'
}

fn test_runtime_array_reduce_propagates_accessor_seed_error() {
	source := 'var arr = [, 1, 2]; Object.defineProperty(arr, "0", { get: function() { throw new RangeError("boom"); }, configurable: true }); try { arr.reduce(function(prev, value) { return value; }); "no"; } catch (e) { e.name; }'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'RangeError'
}

fn test_runtime_array_reduce_right_uses_live_inherited_seed_property() {
	source := 'var proto = {}; Object.defineProperty(proto, "2", { get: function() { return 11; }, configurable: true }); function Con() {} Con.prototype = proto; var child = new Con(); child.length = 3; child[0] = "0"; child[1] = "1"; Object.defineProperty(proto, "2", { value: "20", configurable: true }); var seen = false; Array.prototype.reduceRight.call(child, function(prev, value, index) { if (index === 1) seen = prev === "20"; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_reduce_right_sparse_max_safe_integer_indices() {
	source := 'var arrayLike = { length: Number.MAX_SAFE_INTEGER }; arrayLike[Number.MAX_SAFE_INTEGER - 1] = 1; arrayLike[Number.MAX_SAFE_INTEGER - 3] = 3; var ok = false; try { Array.prototype.reduceRight.call(arrayLike, function(acc, el, index) { acc.push([el, index]); if (el === 3) throw acc; return acc; }, []); } catch (acc) { ok = acc.length === 2 && acc[0][0] === 1 && acc[0][1] === Number.MAX_SAFE_INTEGER - 1 && acc[1][0] === 3 && acc[1][1] === Number.MAX_SAFE_INTEGER - 3; } ok;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true'
}

fn test_runtime_array_delete_index_creates_hole() {
	source := 'var arr = ["1", 2, 3, 4, 5]; delete arr[3]; arr.hasOwnProperty("3") + ":" + (3 in arr) + ":" + arr[3];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'false:false:undefined'
}

fn test_runtime_array_prototype_sparse_assignment_keeps_prior_indices_holes() {
	source := 'Array.prototype[4] = 5; var result = Array.prototype.hasOwnProperty("3") + ":" + (3 in []); delete Array.prototype[4]; result;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'false:false'
}
