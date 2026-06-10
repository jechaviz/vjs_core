module veloscript_core

fn test_runtime_number_prototype_methods_are_exposed_and_detachable() {
	source := 'var n = Number.prototype; var boxed = new Number(15); typeof Number.prototype + ":" + typeof n.toString + ":" + n.toLocaleString.length + ":" + (15).toString(16) + ":" + boxed.toString(16) + ":" + n.toString.call(31, 16) + ":" + n.toLocaleString.call(31) + ":" + n.valueOf.call(boxed) + ":" + n.toFixed.call(1.25, 1) + ":" + n.toExponential.call(10, 1) + ":" + n.toPrecision.call(12.34, 3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:0:f:f:1f:31:15:1.3:1.0e+1:12.3'
}

fn test_runtime_number_prototype_arguments_use_to_number() {
	source := 'var calls = 0; var radix = { valueOf: function() { calls++; return 16; } }; var digits = { valueOf: function() { calls++; return 2; } }; var precision = { valueOf: function() { calls++; return 3; } }; var p = Number.prototype; var symbol = ""; try { (10).toString(Symbol("r")); } catch (e) { symbol = e.name; } var bigint = ""; try { (1).toFixed(2n); } catch (e) { bigint = e.name; } (255).toString(radix) + ":" + p.toString.call(256, radix) + ":" + (1.234).toFixed(digits) + ":" + (10).toExponential(digits) + ":" + (12.34).toPrecision(precision) + ":" + calls + ":" + symbol + ":" + bigint;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ff:100:1.23:1.00e+1:12.3:5:TypeError:TypeError'
}

fn test_runtime_boolean_prototype_methods_are_exposed_and_detachable() {
	source := 'var b = Boolean.prototype; var boxed = new Boolean(1); typeof Boolean.prototype + ":" + typeof b.toString + ":" + true.toString() + ":" + boxed.valueOf() + ":" + b.toString.call(false) + ":" + b.valueOf.call(boxed);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:true:true:false:true'
}

fn test_runtime_boolean_primitive_calls_observe_prototype_chain() {
	source := 'var before = true.toLocaleString(); Boolean.prototype.toString = function () { return typeof this; }; before + ":" + true.toString() + ":" + false.toLocaleString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:boolean:boolean'
}

fn test_runtime_boolean_constructor_surface_and_deleted_to_string_uses_object_to_string() {
	source := 'function isConstructor(f) { try { Reflect.construct(function(){}, [], f); return true; } catch (e) { return false; } } var obj = new Boolean(); var before = typeof obj.constructor.prototype + ":" + Boolean.prototype.isPrototypeOf(obj) + ":" + (obj.constructor.prototype === Boolean.prototype) + ":" + isConstructor(Boolean); delete Boolean.prototype.toString; before + ":" + obj.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'object:true:true:true:[object Boolean]'
}

fn test_runtime_boolean_prototype_constructor_descriptor() {
	source := 'var d = Object.getOwnPropertyDescriptor(Boolean.prototype, "constructor"); var p = Object.getOwnPropertyDescriptor(Boolean, "prototype"); var names = Object.getOwnPropertyNames(Boolean.prototype); (d.value === Boolean) + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + p.writable + ":" + p.enumerable + ":" + p.configurable + ":" + names.includes("constructor") + ":" + (Object.getPrototypeOf(Boolean.prototype) === Object.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:false:false:false:true:true'
}

fn test_runtime_boolean_prototype_is_false_wrapper_receiver() {
	source := 'Boolean.prototype.toString() + ":" + Boolean.prototype.valueOf() + ":" + (Boolean.prototype == false);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:true'
}

fn test_runtime_boolean_reflect_construct_uses_new_target_realm_default_prototype() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var o = Reflect.construct(Boolean, [], C); Object.getPrototypeOf(o) === other.Boolean.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_boolean_prototype_methods_throw_type_error_on_non_boolean_receivers() {
	source := 'var caught = 0; for (var method of ["toString", "valueOf"]) { for (var receiver of [new String(), new Number(), new Date(0), {}, []]) { try { receiver.x = Boolean.prototype[method]; receiver.x(); } catch (e) { if (e.constructor === TypeError) caught++; } } } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '10'
}

fn test_runtime_date_define_property_allows_boolean_method_transfer_check() {
	source := 'var d = new Date(0); Object.defineProperty(d, "toString", { value: Boolean.prototype.toString }); try { d.toString(); "none"; } catch (e) { e.name; }'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_string_prototype_value_of_uses_string_receiver_slot() {
	source := 'var valueOf = String.prototype.valueOf; var caught = 0; try { valueOf.call(true); } catch (e) { if (e.name === "TypeError") caught++; } try { "x" + { valueOf: valueOf }; } catch (e) { if (e.name === "TypeError") caught++; } Object("").valueOf() + ":" + valueOf.call(new String("str")) + ":" + ("a" + new String("b")) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == ':str:ab:2'
}

fn test_runtime_string_object_virtual_indices_are_own_properties() {
	source := 'var s = new String("hi"); var d0 = Object.getOwnPropertyDescriptor(s, "0"); var dl = Object.getOwnPropertyDescriptor(s, "length"); [s.length, s[0], 0 in s, Object.prototype.hasOwnProperty.call(s, "0"), Object.prototype.hasOwnProperty.call(s, "length"), d0.writable, d0.enumerable, d0.configurable, dl.writable, dl.enumerable, dl.configurable].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:h:true:true:true:false:true:false:false:false:false'
}
