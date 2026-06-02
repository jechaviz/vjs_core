module veloscript_core

fn test_runtime_number_prototype_methods_are_exposed_and_detachable() {
	source := 'var n = Number.prototype; var boxed = new Number(15); typeof Number.prototype + ":" + typeof n.toString + ":" + n.toLocaleString.length + ":" + (15).toString(16) + ":" + boxed.toString(16) + ":" + n.toString.call(31, 16) + ":" + n.toLocaleString.call(31) + ":" + n.valueOf.call(boxed) + ":" + n.toFixed.call(1.25, 1) + ":" + n.toExponential.call(10, 1) + ":" + n.toPrecision.call(12.34, 3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:function:0:f:f:1f:31:15:1.3:1.0e+1:12.3'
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

fn test_runtime_string_prototype_value_of_uses_string_receiver_slot() {
	source := 'var valueOf = String.prototype.valueOf; var caught = 0; try { valueOf.call(true); } catch (e) { if (e.name === "TypeError") caught++; } try { "x" + { valueOf: valueOf }; } catch (e) { if (e.name === "TypeError") caught++; } Object("").valueOf() + ":" + valueOf.call(new String("str")) + ":" + ("a" + new String("b")) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == ':str:ab:2'
}
