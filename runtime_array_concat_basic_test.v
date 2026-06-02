module veloscript_core

fn test_runtime_array_concat_boxes_primitive_receiver_only() {
	source := 'var fromReceiver = Array.prototype.concat.call(101); var fromArg = [].concat(101); (fromReceiver[0] instanceof Number) + ":" + (fromArg[0] instanceof Number) + ":" + fromArg[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:101'
}

fn test_runtime_array_concat_preserves_deleted_arguments_holes() {
	source := 'var args = (function(a) { return arguments; })(1, 2, 3); delete args[1]; args[Symbol.isConcatSpreadable] = true; var out = [].concat(args, args); out.hasOwnProperty("1") + ":" + out[1] + ":" + out.hasOwnProperty("4") + ":" + out[4] + ":" + out.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:undefined:false:undefined:6'
}

fn test_runtime_array_concat_propagates_spreadable_arguments_getter_errors() {
	source := 'var args = (function(a) { return arguments; })(1); Object.defineProperty(args, 0, { get: function() { throw new TypeError("boom"); } }); args[Symbol.isConcatSpreadable] = true; var caught = ""; try { [].concat(args); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_concat_uses_mutable_boolean_prototype_for_boxed_receivers() {
	source := 'Boolean.prototype[Symbol.isConcatSpreadable] = true; Boolean.prototype.length = 2; Boolean.prototype[0] = 7; Boolean.prototype[1] = 8; var out = [].concat(new Boolean(true)); out.length + ":" + out[0] + ":" + out[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:7:8'
}

fn test_runtime_array_concat_uses_mutable_number_and_string_prototypes_for_wrappers() {
	source := 'Number.prototype[Symbol.isConcatSpreadable] = true; Number.prototype.length = 2; Number.prototype[0] = 9; Number.prototype[1] = 10; String.prototype[Symbol.isConcatSpreadable] = true; var n = [].concat(new Number(1)); var s = [].concat(new String("xy")); n.join("-") + ":" + s.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9-10:x-y'
}

fn test_runtime_array_concat_spreads_function_own_and_prototype_values() {
	source := 'var fn = function(a, b, c) {}; fn[Symbol.isConcatSpreadable] = true; fn[0] = 1; fn[1] = 2; fn[2] = 3; var own = [].concat(fn).join("-"); Function.prototype[Symbol.isConcatSpreadable] = true; Function.prototype[0] = 4; Function.prototype[1] = 5; var proto = [].concat(function(a, b) {}).join("-"); own + ":" + proto;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2-3:4-5'
}

fn test_runtime_array_concat_spreads_regexp_own_and_prototype_values() {
	source := 'var re = /abc/; re[Symbol.isConcatSpreadable] = true; re[0] = 1; re[1] = 2; re.length = 2; var own = [].concat(re).join("-"); RegExp.prototype[Symbol.isConcatSpreadable] = true; RegExp.prototype.length = 2; RegExp.prototype[0] = 3; RegExp.prototype[1] = 4; var proto = [].concat(/x/).join("-"); own + ":" + proto;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2:3-4'
}

fn test_runtime_array_concat_copies_inherited_object_prototype_values_from_holes() {
	source := 'var a = [0]; a.length = 3; Object.prototype[2] = 2; var b = a.concat(); a[2] + ":" + b[2] + ":" + b.hasOwnProperty("1") + ":" + b.hasOwnProperty("2");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:2:false:true'
}

fn test_runtime_array_concat_keeps_spreadable_sparse_object_compact() {
	source := 'var obj = { length: 4000 }; obj[Symbol.isConcatSpreadable] = true; var out = [].concat(obj); out.length + ":" + out.hasOwnProperty("3999") + ":" + out[3999];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4000:false:undefined'
}

fn test_runtime_test262_same_value_uses_array_identity_not_content() {
	source := 'var x = [0, 1]; var y = x.concat(); assert.notSameValue(y, x); "ok";'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_object_prototype_can_inherit_array_concat() {
	source := 'Object.prototype.length = 2; Object.prototype.concat = Array.prototype.concat; Object.prototype[1] = 1; var x = {0: 0}; var out = x.concat(); out.length + ":" + (out[0] === x) + ":" + out[1] + ":" + out.hasOwnProperty("1");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true:1:false'
}
