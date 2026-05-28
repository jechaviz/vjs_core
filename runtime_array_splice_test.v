module veloscript_core

fn test_runtime_array_splice_is_generic_for_object_receivers() {
	source := 'var obj = {0: "a", 3: "d", length: 4}; var removed = Array.prototype.splice.call(obj, 1, 1, "x", "y"); removed.length + ":" + removed.hasOwnProperty("0") + ":" + obj.length + ":" + obj[0] + ":" + obj[1] + ":" + obj[2] + ":" + (3 in obj) + ":" + obj[4];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false:5:a:x:y:false:d'
}

fn test_runtime_array_splice_copies_inherited_removed_values() {
	source := 'Array.prototype[0] = -1; var x = []; x.length = 1; var removed = x.splice(0, 1); removed.length + ":" + removed[0] + ":" + x.length + ":" + x[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:-1:0:-1'
}

fn test_runtime_array_splice_uses_species_result() {
	source := 'var instance = []; var arg = -1; function C(length) { arg = length; return instance; } var a = [1, 2, 3]; a.constructor = {}; a.constructor[Symbol.species] = C; var out = a.splice(1); (out === instance) + ":" + arg + ":" + out.length + ":" + out.hasOwnProperty("0") + ":" + out[0] + ":" + out.hasOwnProperty("1") + ":" + out[1] + ":" + out.join(",") + ":" + a.length + ":" + a[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:2:2:true:2:true:3:2,3:1:1'
}

fn test_runtime_array_splice_ignores_constructor_for_non_arrays() {
	source := 'var calls = 0; var obj = {length: 0}; Object.defineProperty(obj, "constructor", { get: function() { calls++; } }); var out = Array.prototype.splice.call(obj); calls + ":" + Array.isArray(out) + ":" + out.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:true:0'
}

fn test_runtime_array_splice_throws_for_non_writable_length() {
	source := 'var a = [0, 1, 2]; Object.defineProperty(a, "length", { writable: false }); var caught = ""; try { a.splice(1, 2, 4); } catch (e) { caught = e.name; } caught + ":" + a.length + ":" + a[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:3:4'
}

fn test_runtime_array_splice_handles_sparse_safe_integer_growth() {
	source := 'var obj = {"9007199254740985": "a", "9007199254740986": "b", "9007199254740987": "c", "9007199254740989": "d", length: Number.MAX_SAFE_INTEGER - 1}; var removed = Array.prototype.splice.call(obj, 9007199254740986, 0, "x"); removed.length + ":" + obj.length + ":" + obj["9007199254740986"] + ":" + obj["9007199254740987"] + ":" + obj["9007199254740988"] + ":" + ("9007199254740989" in obj) + ":" + obj["9007199254740990"];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:9007199254740991:x:b:c:false:d'
}
