module veloscript_core

fn test_runtime_uint8_array_constructor_from_iterable() {
	result := run('var a = new Uint8Array([257, -1, 2.9]); a.length + ":" + a[0] + ":" + a[1] + ":" + a[2] + ":" + Array.from(a).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:1:255:2:1-255-2'
}

fn test_runtime_typed_array_length_and_bytes() {
	result := run('var a = new Int32Array(3); var b = new Float64Array([1.5]); a.length + ":" + a[0] + ":" + Int32Array.BYTES_PER_ELEMENT + ":" + b.BYTES_PER_ELEMENT + ":" + b[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:0:4:8:1.5'
}

fn test_runtime_typed_array_length_argument_uses_to_index_for_primitives() {
	source := 'var values = [new Uint8Array("0").length, new Uint8Array("1").length, new Uint8Array(true).length, new Uint8Array(undefined).length, new Uint8Array(1.9).length, new Uint8Array(-0.1).length]; var errors = []; try { new Uint8Array(-1); } catch (e) { errors.push(e.name); } try { new Uint8Array(Infinity); } catch (e) { errors.push(e.name); } try { new Uint8Array(Symbol("1")); } catch (e) { errors.push(e.name); } values.join("-") + ":" + errors.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0-1-1-0-1-0:RangeError-RangeError-TypeError'
}

fn test_runtime_typed_array_dynamic_constructor_views_share_resizable_buffer_identity() {
	source := 'var ctor = Uint16Array; var rab = new ArrayBuffer(8, {maxByteLength: 16}); var fixed = new ctor(rab, 0, 4); var tracking = new ctor(rab, 0); var writer = new ctor(rab); writer[3] = 3; var before = Array.prototype.at.call(fixed, -1) + ":" + Array.prototype.at.call(tracking, -1); rab.resize(6); before + ":" + Array.prototype.at.call(fixed, -1) + ":" + Array.prototype.at.call(tracking, -1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:3:undefined:0'
}

fn test_runtime_typed_array_byte_length_and_offset_seed() {
	result := run('var a = new Uint16Array([1, 2, 3]); var b = new Float64Array(2); a.length + ":" + a.byteLength + ":" + a.byteOffset + ":" + b.byteLength + ":" + Uint16Array.BYTES_PER_ELEMENT;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:6:0:16:2'
}

fn test_runtime_typed_array_from_array_buffer_reads_and_writes_bytes() {
	result := run('var buffer = new ArrayBuffer(4); var view = new Uint8Array(buffer); view[0] = 1; view[3] = 4; var again = new Uint8Array(buffer); again.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-0-0-4'
}

fn test_runtime_typed_array_shared_buffer_uses_raw_element_bytes() {
	source := 'var f64 = new Float64Array([4000.0000000000005]); var u64 = new BigUint64Array(f64.buffer); u64[0] -= 1n; var down = f64[0]; u64[0] += 2n; var up = f64[0]; var i16 = new Int16Array([-1]); var u8 = new Uint8Array(i16.buffer); Object.is(down, 4000) + ":" + Object.is(up, 4000.000000000001) + ":" + u8.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:255-255'
}

fn test_runtime_typed_array_constructor_accepts_iterable_and_array_like_objects() {
	source := 'var iterable = {}; iterable[Symbol.iterator] = function() { return [1, 2][Symbol.iterator](); }; var arrayLike = {length: 2}; arrayLike[0] = "3"; arrayLike[1] = "4"; new Uint8Array(iterable).join("-") + ":" + new Uint8Array(arrayLike).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:3-4'
}

fn test_runtime_typed_array_array_source_observes_iterator_overrides() {
	source := 'var own = [1, 2]; own[Symbol.iterator] = function() { return [9][Symbol.iterator](); }; var ownResult = new Uint8Array(own).join("-"); var original = Array.prototype[Symbol.iterator]; Array.prototype[Symbol.iterator] = function() { return [8][Symbol.iterator](); }; var protoResult = new Uint8Array([1, 2]).join("-"); Array.prototype[Symbol.iterator] = original; ownResult + ":" + protoResult;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9:8'
}

fn test_runtime_typed_array_object_argument_uses_iterator_and_array_like_get() {
	source := 'var proto = Object.getPrototypeOf([].values()); var original = proto.next; var values = [1, 2, 3, 4]; proto.next = function() { var done = values.length === 0; return { value: values.pop(), done: done }; }; var iterated = new Uint8Array([0]).join("-"); proto.next = original; var errors = []; try { new Uint8Array({ length: Symbol("1") }); } catch (e) { errors.push(e.name); } try { new Uint8Array({ length: Math.pow(2, 53) }); } catch (e) { errors.push(e.name); } var abruptLength = {}; Object.defineProperty(abruptLength, "length", { get: function() { throw new RangeError("length"); } }); try { new Uint8Array(abruptLength); } catch (e) { errors.push(e.name); } var abruptIndex = { length: 3 }; Object.defineProperty(abruptIndex, "1", { get: function() { throw new RangeError("index"); } }); try { new Uint8Array(abruptIndex); } catch (e) { errors.push(e.name); } var newTarget = function() {}.bind(null); Object.defineProperty(newTarget, "prototype", { get: function() { throw new RangeError("proto"); } }); try { Reflect.construct(Uint8Array, [{}], newTarget); } catch (e) { errors.push(e.name); } iterated + ":" + errors.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4-3-2-1:TypeError-RangeError-RangeError-RangeError-RangeError'
}

fn test_runtime_typed_array_constructor_rejects_oob_resizable_source_views() {
	source := 'var TA = Uint8Array; var rab = new ArrayBuffer(4, {maxByteLength: 8}); var writer = new TA(rab); for (var i = 0; i < 4; i++) writer[i] = i + 1; var fixed = new TA(rab, 0, 4); var fixedOffset = new TA(rab, 2, 2); var tracking = new TA(rab, 0); var trackingOffset = new TA(rab, 2); function copy(view) { try { return Array.from(new TA(view)).join("-"); } catch (e) { return e.name; } } var before = [copy(fixed), copy(fixedOffset), copy(tracking), copy(trackingOffset)].join("|"); rab.resize(3); var shrink3 = [copy(fixed), copy(fixedOffset), copy(tracking), copy(trackingOffset)].join("|"); rab.resize(1); var shrink1 = [copy(fixed), copy(fixedOffset), copy(tracking), copy(trackingOffset)].join("|"); rab.resize(0); var shrink0 = [copy(fixed), copy(fixedOffset), copy(tracking), copy(trackingOffset)].join("|"); rab.resize(6); writer = new TA(rab); for (var j = 0; j < 6; j++) writer[j] = j + 1; var grown = [copy(fixed), copy(fixedOffset), copy(tracking), copy(trackingOffset)].join("|"); before + "/" + shrink3 + "/" + shrink1 + "/" + shrink0 + "/" + grown;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-2-3-4|3-4|1-2-3-4|3-4/TypeError|TypeError|1-2-3|3/TypeError|TypeError|1|TypeError/TypeError|TypeError||TypeError/1-2-3-4|3-4|1-2-3-4-5-6|3-4-5-6'
}

fn test_runtime_typed_array_instances_expose_constructor_prototype() {
	source := 'var view = new BigInt64Array(new SharedArrayBuffer(8)); var proto = Object.getPrototypeOf(view); var Ctor = proto.constructor; (proto === BigInt64Array.prototype) + ":" + (new Ctor(new SharedArrayBuffer(Ctor.BYTES_PER_ELEMENT))).length + ":" + proto.BYTES_PER_ELEMENT;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:8'
}

fn test_runtime_typed_array_constructor_rechecks_buffer_after_offset_conversion() {
	source := 'var buffer = new ArrayBuffer(4); var offset = { valueOf: function() { $262.detachArrayBuffer(buffer); return 0; } }; var caught = ""; try { new Uint8Array(buffer, offset); } catch (e) { caught = e.name; } caught + ":" + buffer.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true'
}

fn test_runtime_typed_array_constructor_rechecks_buffer_after_length_conversion() {
	source := 'var buffer = new ArrayBuffer(4); var length = { valueOf: function() { $262.detachArrayBuffer(buffer); return 1; } }; var caught = ""; try { new Uint8Array(buffer, 0, length); } catch (e) { caught = e.name; } caught + ":" + buffer.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true'
}

fn test_runtime_typed_array_reflect_construct_reads_new_target_prototype() {
	source := 'var buffer = new ArrayBuffer(8); var newTarget = function() {}.bind(null); var calls = 0; Object.defineProperty(newTarget, "prototype", { get: function() { calls += 1; throw new RangeError("boom"); } }); var caught = ""; try { Reflect.construct(Uint8Array, [buffer], newTarget); } catch (e) { caught = e.name; } caught + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:1'
}

fn test_runtime_typed_array_constructor_requires_new_for_direct_calls() {
	source := 'var names = []; try { Uint8Array(new ArrayBuffer(4)); } catch (e) { names.push(e.name); } try { Uint8Array(new SharedArrayBuffer(4)); } catch (e) { names.push(e.name); } names.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_typed_array_constructor_preserves_buffer_byte_offset() {
	source := 'var buffer = new ArrayBuffer(16); var offset = { valueOf: function() { return 8; } }; var ta = new Uint8Array(buffer, offset); ta.byteOffset + ":" + (Object.getPrototypeOf(ta) === Uint8Array.prototype) + ":" + (ta.constructor === Uint8Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8:true:true'
}

fn test_runtime_typed_array_reflect_construct_uses_effective_prototype_constructor() {
	source := 'var custom = {}; function C() {} C.prototype = custom; var ta = Reflect.construct(Uint8Array, [new ArrayBuffer(8)], C); var other = $262.createRealm().global; var OtherC = new other.Function(); OtherC.prototype = null; var otherTa = Reflect.construct(Uint8Array, [new ArrayBuffer(8)], OtherC); (Object.getPrototypeOf(ta) === custom) + ":" + (ta.constructor === Object) + ":" + (Object.getPrototypeOf(otherTa) === other.Uint8Array.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_typed_array_define_property_numeric_indices() {
	source := 'var a = new Uint8Array([1]); var ok = Reflect.defineProperty(a, "0", { value: 7, configurable: true, enumerable: true, writable: true }); var bad = Reflect.defineProperty(a, "1", { value: 2, configurable: true, enumerable: true, writable: true }); var fraction = Reflect.defineProperty(a, "0.000001", { value: 2, configurable: true, enumerable: true, writable: true }); var caught = ""; try { Object.defineProperty(a, "-0", { value: 1, configurable: true, enumerable: true, writable: true }); } catch (e) { caught = e.name; } var d = Object.getOwnPropertyDescriptor(a, "0"); ok + ":" + a[0] + ":" + d.configurable + ":" + d.enumerable + ":" + d.writable + ":" + bad + ":" + fraction + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:7:true:true:true:false:false:TypeError'
}

fn test_runtime_typed_array_define_property_value_conversion_errors() {
	source := 'var a = new Uint8Array([1]); var calls = 0; var value = { valueOf: function() { calls += 1; throw new RangeError("boom"); } }; var caught = ""; try { Object.defineProperty(a, "0", { value: value }); } catch (e) { caught = e.name; } caught + ":" + calls + ":" + a[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:1:1'
}

fn test_runtime_typed_array_define_property_detach_during_value_conversion() {
	source := 'var a = new Uint8Array([17]); var ok = Reflect.defineProperty(a, 0, { value: { valueOf: function() { $262.detachArrayBuffer(a.buffer); return 42; } } }); ok + ":" + a[0] + ":" + a.buffer.detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:undefined:true'
}

fn test_runtime_typed_array_define_property_ordinary_keys_and_extensibility() {
	source := 'var a = new Uint8Array([1]); var data = Reflect.defineProperty(a, "1.0", { value: 42, writable: true, configurable: true }); var d = Object.getOwnPropertyDescriptor(a, "1.0"); var s = Symbol("s"); var sym = Reflect.defineProperty(a, s, { value: 5, configurable: true }); a[s] = 9; var sd = Object.getOwnPropertyDescriptor(a, s); var b = new Uint8Array([1]); Object.preventExtensions(b); var blocked = Reflect.defineProperty(b, "foo", { value: 1 }); data + ":" + a["1.0"] + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sym + ":" + a[s] + ":" + sd.writable + ":" + sd.enumerable + ":" + sd.configurable + ":" + blocked + ":" + Object.getOwnPropertyDescriptor(b, "foo");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:42:true:false:true:true:5:false:false:true:false:undefined'
}

fn test_runtime_typed_array_get_own_property_descriptor_detached_index() {
	source := 'var a = new Uint8Array([1]); var before = Object.getOwnPropertyDescriptor(a, "0").value; $262.detachArrayBuffer(a.buffer); var after = Object.getOwnPropertyDescriptor(a, "0"); var reflect = Reflect.getOwnPropertyDescriptor(a, "0"); before + ":" + after + ":" + reflect;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:undefined:undefined'
}

fn test_runtime_typed_array_for_in_skips_detached_indices() {
	source := 'var a = new Uint8Array(3); a.foo = 1; $262.detachArrayBuffer(a.buffer); var keys = []; for (var key in a) { keys.push(key); } keys.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'foo'
}

fn test_runtime_typed_array_has_property_detached_and_resizable_indices() {
	source := 'var rab = new ArrayBuffer(4, {maxByteLength: 8}); var fixed = new Uint8Array(rab, 1, 2); var tracking = new Uint8Array(rab); var before = [Reflect.has(fixed, 0), Reflect.has(fixed, 2), Reflect.has(tracking, 3), Reflect.has(tracking, 4)].join(","); rab.resize(1); var after = [Reflect.has(fixed, 0), Reflect.has(tracking, 0), Reflect.has(tracking, 1)].join(","); $262.detachArrayBuffer(rab); before + ":" + after + ":" + Reflect.has(tracking, 0);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true,false,true,false:false,true,false:false'
}

fn test_runtime_typed_array_has_property_uses_ordinary_prototype_chain_for_non_indices() {
	source := 'var TypedArray = Object.getPrototypeOf(Uint8Array); var a = new Uint8Array(1); var before = Reflect.has(a, "1.0"); TypedArray.prototype["1.0"] = 42; TypedArray.prototype.foo = 42; var inherited = Reflect.has(a, "1.0"); var foo = Reflect.has(a, "foo"); delete TypedArray.prototype["1.0"]; Object.defineProperty(a, "1.0", {value: 7}); var own = Reflect.has(a, "1.0"); function probe(TA) { TA.prototype.bar = 42; var local = new TA(1); return Reflect.has(local, "foo") + ":" + Reflect.has(local, "subarray") + ":" + Reflect.has(local, "bar"); } before + ":" + inherited + ":" + foo + ":" + own + ":" + probe(Uint8Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:true:true:true:true:true:true'
}

fn test_runtime_typed_array_has_property_accelerator_preserves_intrinsic_prototype_updates() {
	source := 'var typedArrayConstructors = [Uint8Array]; var TypedArray = Object.getPrototypeOf(Int8Array); function testWithAllTypedArrayConstructors(f, constructors) { throw new Test262Error("slow all"); } function testWithTypedArrayConstructors(f, constructors) { var ctors = constructors || typedArrayConstructors; testWithAllTypedArrayConstructors(f, ctors); } TypedArray.prototype.foo = 42; var out = ""; testWithTypedArrayConstructors(function(TA, makeCtorArg) { var sample = new TA(makeCtorArg(1)); TA.prototype.bar = 42; out = Reflect.has(sample, "foo") + ":" + Reflect.has(sample, "bar"); }); out;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_typed_array_has_property_avoids_parent_for_numeric_indices() {
	source := 'var a = new Uint8Array(1); var proxy = new Proxy(Object.getPrototypeOf(a), { has: function() { throw new RangeError("boom"); } }); Object.setPrototypeOf(a, proxy); var numeric = Reflect.has(a, 0) + ":" + Reflect.has(a, 1); var caught = false; try { Reflect.has(a, "foo"); } catch (e) { caught = e.name === "RangeError"; } numeric + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true'
}

fn test_runtime_with_statement_uses_typed_array_has_property() {
	source := 'var objectValue = 0; with ({x: 7}) { objectValue = x; } var a = new Uint8Array([1]); $262.detachArrayBuffer(a.buffer); var numericValue = 0; with (a) { numericValue = Infinity; } objectValue + ":" + (numericValue === Infinity);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7:true'
}

fn test_runtime_typed_array_internal_get_ordinary_keys() {
	source := 'var T = Object.getPrototypeOf(Uint8Array.prototype); T.baz = "proto"; var s = Symbol("k"); T[s] = "sym-proto"; var a = new Uint8Array([4]); a.foo = "own"; Object.defineProperty(a, "bar", { get: function(){ return "getter"; } }); a[s] = "sym-own"; a.foo + ":" + a.bar + ":" + a.baz + ":" + a[s] + ":" + Reflect.get(a, "baz");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'own:getter:proto:sym-own:proto'
}

fn test_runtime_typed_array_internal_get_numeric_index_boundaries() {
	source := 'var a = new Uint8Array([4]); var T = Object.getPrototypeOf(Uint8Array.prototype); T["-0"] = "bad"; T["1.0"] = "proto"; a["1.0"] = "own"; a["0"] + ":" + a["-0"] + ":" + a["1"] + ":" + a["1.0"];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:undefined:undefined:own'
}

fn test_runtime_typed_array_internal_delete_numeric_indices() {
	source := 'var a = new Uint8Array([1]); var loose0 = delete a[0]; var looseOob = delete a[1]; var looseMinus = delete a["-0"]; function strictDelete(x) { "use strict"; delete x[0]; } var strictName = ""; try { strictDelete(a); } catch (e) { strictName = e.name; } loose0 + ":" + looseOob + ":" + looseMinus + ":" + strictName + ":" + a[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:true:true:TypeError:1'
}

fn test_runtime_typed_array_internal_delete_ordinary_keys() {
	source := 'var a = new Uint8Array(1); a.foo = 1; var own = delete a.foo; Object.defineProperty(a, "bar", { get: function() { return 1; } }); function strictDelete(x) { "use strict"; delete x.bar; } var strictName = ""; try { strictDelete(a); } catch (e) { strictName = e.name; } var T = Object.getPrototypeOf(Uint8Array.prototype); T.baz = 1; own + ":" + (a.foo === undefined) + ":" + strictName + ":" + delete a.baz;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:TypeError:true'
}

fn test_runtime_typed_array_own_property_keys_order_and_resizable_length() {
	source := 'var s = Symbol("s"); var sample = new Uint8Array([1, 2, 3]); sample.test262 = 1; sample.ecma262 = 2; sample[s] = 3; var keys = Reflect.ownKeys(sample); var hidden = new Uint8Array(0); Object.defineProperty(hidden, "secret", {value: 1}); var rab = new ArrayBuffer(4, {maxByteLength: 5}); var fixed = new Uint8Array(rab, 1, 2); var fixedKeys = Reflect.ownKeys(fixed).join(","); var view = new Uint8Array(rab, 1); var before = Reflect.ownKeys(view).join(","); rab.resize(5); var grown = Reflect.ownKeys(view).join(","); rab.resize(1); var shrunk = Reflect.ownKeys(view).join(","); [keys[0], keys[1], keys[2], keys[3], keys[4], keys[5] === s].join(",") + ":" + Reflect.ownKeys(hidden).join(",") + ":" + Object.keys(hidden).join(",") + ":" + fixedKeys + ":" + before + ":" + grown + ":" + shrunk;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0,1,2,test262,ecma262,true:secret::0,1:0,1,2:0,1,2,3:'
}
