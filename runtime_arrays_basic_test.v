module veloscript_core

fn test_runtime_reads_array_index_and_length() {
	result := run('var a = [1, 2, 3]; a[1] + a.length;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_assigns_array_index() {
	result := run('var a = [1, 2]; a[1] = 5; a[1];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_assigning_array_index_extends_logical_length() {
	result := run('var a = Array(100); a[100] = 1; var first = a.length; a[199] = 1; first + ":" + a.length;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '101:200'
}

fn test_runtime_assigning_huge_array_index_extends_length_without_materializing() {
	source := 'var a = []; a[2147483648] = 1; var first = a.length; a[4294967294] = 1; first + ":" + a.length + ":" + a[4294967294];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2147483649:4294967295:1'
}

fn test_runtime_array_prototype_is_exotic_array_object() {
	source := 'Array.prototype[2] = 42; Array.prototype.length + ":" + Array.prototype[0] + ":" + Array.prototype[1] + ":" + Array.prototype[2] + ":" + ({}).toString.call(Array.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:undefined:undefined:42:[object Array]'
}

fn test_runtime_new_arrays_keep_exotic_array_prototype_link() {
	source := 'Object.getPrototypeOf([]) === Array.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_constructed_objects_preserve_custom_prototype_identity() {
	source := 'function C() {} var o = new C(); Object.getPrototypeOf(o) === C.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_filter_species_preserves_custom_prototype() {
	source := 'var a = []; function C() {} a.constructor = {}; a.constructor[Symbol.species] = C; var out = a.filter(function() { return true; }); Object.getPrototypeOf(out) === C.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_filter_species_returns_empty_constructed_instance() {
	source := 'var instance = []; function C() { return instance; } var a = [1]; a.constructor = {}; a.constructor[Symbol.species] = C; var out = a.filter(function() { return false; }); out === instance;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_filter_rejects_non_extensible_species_target() {
	source := 'function C() { Object.preventExtensions(this); } var a = [1]; a.constructor = {}; a.constructor[Symbol.species] = C; try { a.filter(function() { return true; }); "no"; } catch (e) { e.name; }'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_filter_rejects_non_configurable_species_index() {
	source := 'function C() { Object.defineProperty(this, "0", { value: 0, configurable: false, writable: true }); } var a = [1]; a.constructor = {}; a.constructor[Symbol.species] = C; try { a.filter(function() { return true; }); "no"; } catch (e) { e.name; }'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_filter_species_uses_live_native_constructor_alias() {
	source := 'var a = []; function C() {} var O = $262.createRealm().global.Object; a.constructor = O; O[Symbol.species] = C; var out = a.filter(function() { return true; }); Object.getPrototypeOf(out) === C.prototype;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_array_filter_ignores_cross_realm_array_species() {
	source := 'var a = []; var calls = 0; var A = $262.createRealm().global.Array; a.constructor = A; Object.defineProperty(A, Symbol.species, { get: function() { calls++; } }); Object.defineProperty(Array, Symbol.species, { get: function() { calls++; } }); var out = a.filter(function() { return true; }); (Object.getPrototypeOf(out) === Array.prototype) + ":" + calls;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0'
}

fn test_runtime_array_length_assignment_coerces_number_object_and_deletes_indexes() {
	source := 'var a = []; a[1] = 1; a[3] = 3; a[5] = 5; a.length = 4; var first = a.length + ":" + a[5] + ":" + a[3]; a.length = new Number(6); first + ":" + a.length + ":" + a[5];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:undefined:3:6:undefined'
}

fn test_runtime_array_define_property_length_updates_logical_length() {
	source := 'var args = (function(a) { return arguments; })(1, 2, 3); Object.defineProperty(args, "length", { value: 6 }); args[Symbol.isConcatSpreadable] = true; var out = [].concat(args); out.length + ":" + out[0] + ":" + out[3];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6:1:undefined'
}

fn test_runtime_assigns_array_max_uint32_as_property() {
	result := run('var a = []; a[4294967295] = "not an array element"; a[4294967295] + ":" + a.length;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'not an array element:0'
}

fn test_runtime_array_to_string_respects_prototype_replacement() {
	source := 'Array.prototype.toString = Object.prototype.toString; var empty = Array(); var filled = Array(0, 1, 2); empty.toString() + ":" + filled.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Array]:[object Array]'
}

fn test_runtime_array_fill_call_boxes_boolean_without_rebinding_literal() {
	source := 'var boxed = Array.prototype.fill.call(true); (boxed instanceof Boolean) + ":" + true;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_array_fill_materializes_holes_in_range() {
	source := 'var a = [, , , , 0]; a.fill(8, 1, 3); a[0] + ":" + a[1] + ":" + a[2] + ":" + a[3] + ":" + a[4];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:8:8:undefined:0'
}

fn test_runtime_array_fill_materializes_constructed_length_holes() {
	source := 'var value = []; var a = Array(2).fill(value); a.length + ":" + (a[0] === value) + ":" + (a[1] === value) + ":" + Array.isArray(a[0]);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:true:true:true'
}

fn test_runtime_array_fill_call_propagates_object_setter_throw() {
	source := 'var o = {length: 1}; Object.defineProperty(o, "0", {set: function() { throw new TypeError("boom"); }}); var caught = ""; try { Array.prototype.fill.call(o, 1); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_filter_observes_callback_added_indices() {
	source := 'var src = [1, 2, , 4, 5]; var out = src.filter(function() { src[2] = 3; src[5] = 6; return true; }); out.length + ":" + out.join("-") + ":" + src.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:1-2-3-4-5:6'
}

fn test_runtime_delete_nested_array_index_marks_hole() {
	source := 'Array.prototype[1] = 1; var before = [0, , 2].filter(function() { return true; }).length; delete Array.prototype[1]; var after = [0, , 2].filter(function() { return true; }).length; before + ":" + after;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:2'
}

fn test_runtime_array_filter_stops_after_getter_throw() {
	source := 'var accessed = false; var obj = {0: 11, 5: 10, length: 20}; Object.defineProperty(obj, "1", { get: function() { throw new RangeError("boom"); }, configurable: true }); try { Array.prototype.filter.call(obj, function(v, i) { if (i > 1) accessed = true; return true; }); } catch (e) {} accessed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false'
}

fn test_runtime_array_filter_rejects_non_object_constructor_before_callback() {
	source := 'var calls = 0; var a = [1]; a.constructor = 1; var caught = ""; try { a.filter(function() { calls++; return true; }); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}

fn test_runtime_array_filter_propagates_constructor_getter_before_callback() {
	source := 'var calls = 0; var a = [1]; Object.defineProperty(a, "constructor", { get: function() { throw new RangeError("boom"); } }); var caught = ""; try { a.filter(function() { calls++; return true; }); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:0'
}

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
	assert result.value.display() == '2:true:1:false'
}

fn test_runtime_assigns_object_property() {
	result := run('var o = {a: 1}; o.b = 2; o["b"];', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_supports_post_increment_statement() {
	result := run('var i = 0; i++; i;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_supports_post_increment_expression() {
	result := run('var i = 0; var values = [4, 5]; values[i++] + ":" + i;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '4:1'
}

fn test_runtime_supports_compound_assignment() {
	result := run('var x = 2; x += 3; x *= 2; x;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_supports_sequence_expression_statement() {
	result := run('var a = 0; var b = 0; a = 1, b = 2; a + ":" + b;', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:2'
}

fn test_runtime_break_exits_loop() {
	result := run('var i = 0; while (true) { i++; if (i === 3) { break; } } i;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}
