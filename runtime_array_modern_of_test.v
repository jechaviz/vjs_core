module veloscript_core

fn test_runtime_array_of_call_uses_custom_constructor() {
	source := 'function Coop() {} var coop = Array.of.call(Coop, "Mike", "Rick", "Leo"); coop.length + ":" + coop[0] + ":" + coop[2] + ":" + (coop instanceof Coop);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:Mike:Leo:true'
}

fn test_runtime_array_of_call_propagates_data_property_abrupts() {
	source := 'function T1() { Object.preventExtensions(this); } function T2() { Object.defineProperty(this, 0, { configurable: false, writable: true, enumerable: true }); } var a = ""; var b = ""; try { Array.of.call(T1, "Bob"); a = "no"; } catch (e) { a = e.name; } try { Array.of.call(T2, "Bob"); b = "no"; } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_array_of_call_propagates_proxy_define_property_abrupt() {
	source := 'function T() { return new Proxy({}, { defineProperty: function() { throw new TypeError("boom"); } }); } var caught = ""; try { Array.of.call(T, "Bob"); caught = "no"; } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_of_call_persists_proxy_target_writes_without_traps() {
	source := 'function T() { return new Proxy({}, {}); } var out = Array.of.call(T, "Bob"); out.length + ":" + out[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:Bob'
}

fn test_runtime_array_of_call_propagates_length_setter_abrupt() {
	source := 'function T() { Object.defineProperty(this, "length", { set: function() { throw new TypeError("boom"); } }); } var caught = ""; try { Array.of.call(T); caught = "no"; } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}
