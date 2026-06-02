module veloscript_core

fn test_runtime_typed_array_from_and_of_statics() {
	result := run('var a = Uint8Array.from([256, 5]); var b = Float64Array.of(1, 2.5); a.join("-") + ":" + b.join("-") + ":" + typeof Uint8Array.from;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-5:1-2.5:function'
}

fn test_runtime_typed_array_constructor_metadata_is_lazy_own_property() {
	source := 'var length = Object.getOwnPropertyDescriptor(Uint8Array, "length"); var name = Object.getOwnPropertyDescriptor(Uint8Array, "name"); var names = Object.getOwnPropertyNames(Uint8Array); var before = Uint8Array.length + ":" + Uint8Array.name + ":" + length.writable + ":" + name.writable + ":" + names.includes("length") + ":" + names.includes("name"); delete Uint8Array.length; var deleted = Object.hasOwn(Uint8Array, "length"); Object.defineProperty(Uint8Array, "length", { value: 9 }); before + ":" + deleted + ":" + Uint8Array.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:Uint8Array:false:false:true:true:false:9'
}

fn test_runtime_typed_array_from_iterable_uses_single_iterator_method_get() {
	source := 'var gets = 0; var calls = 0; var constructed = 0; var custom = new Float64Array(1); function C(len) { constructed = len; return custom; } var src = Object.defineProperty({}, Symbol.iterator, { get: function() { gets++; return function() { calls++; return ["4"][Symbol.iterator](); }; } }); var out = Float64Array.from.call(C, src, function(value) { return value + value; }); var iterableReport = gets + ":" + calls + ":" + constructed + ":" + out[0] + ":" + out.length; function Test262Error(message) { this.name = "Test262Error"; this.message = message; } var TypedArray = Object.getPrototypeOf(Uint8Array); var source = {}; Object.defineProperty(source, "length", { get: function() { throw new Test262Error("length"); } }); var caught = ""; try { TypedArray.from(source); } catch (e) { caught = e.name; } iterableReport + "|" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1:44:1|Test262Error'
}

fn test_runtime_typed_array_from_ignores_oob_write_after_mapper_detaches_target() {
	source := 'var ab = new ArrayBuffer(3); var target = new Int8Array(ab); var values = [0, 1, 2]; var result = Int32Array.from.call(function() { return target; }, values, function(value) { if (value === 1) $262.detachArrayBuffer(ab); return value + 10; }); (result === target) + ":" + result.length + ":" + ab.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0:true'
}

fn test_runtime_uint8_array_hex_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromHex("0aff"); var target = new Uint8Array(3); var report = target.setFromHex("0102ff"); bytes.toHex() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toHex() + ":" + typeof Uint8Array.fromHex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0aff:10-255:6:3:0102ff:function'
}

fn test_runtime_uint8_array_base64_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromBase64("AQID"); var target = new Uint8Array(2); var report = target.setFromBase64("ChQ="); bytes.toBase64() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toBase64() + ":" + typeof Uint8Array.fromBase64;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AQID:1-2-3:4:2:ChQ=:function'
}

fn test_runtime_uint8_array_base64_and_hex_reject_invalid_input() {
	mut rejected_base64 := false
	uint8_array_from_base64_value('!!!!') or {
		assert err.msg().contains('invalid base64 digit')
		rejected_base64 = true
	}
	assert rejected_base64, 'invalid base64 input should fail'
	mut rejected_hex := false
	uint8_array_from_hex_value('0xzz') or {
		assert err.msg().contains('invalid hex digit')
		rejected_hex = true
	}
	assert rejected_hex, 'invalid hex input should fail'
}
