module veloscript_core

fn test_runtime_typed_array_symbol_iterator_matches_values_surface() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var same = T.prototype[Symbol.iterator] === T.prototype.values; var d = Object.getOwnPropertyDescriptor(T.prototype, Symbol.iterator); var a = new Uint8Array([7, 8]); var it = T.prototype[Symbol.iterator].call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.values(); } catch (e) { caught = e.name; } same + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + it.next().value + ":" + it.next().value + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:true:7:8:TypeError'
}

fn test_runtime_typed_array_entries_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "entries"); var a = new Uint8Array([7, 8]); var it = T.prototype.entries.call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var first = it.next().value; var second = it.next().value; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.entries(); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + first[0] + "-" + first[1] + ":" + second[0] + "-" + second[1] + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'entries:0:true:false:true:true:0-7:1-8:TypeError'
}

fn test_runtime_typed_array_keys_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "keys"); var a = new Uint8Array([7, 8]); var it = T.prototype.keys.call(a); var arrayIteratorProto = Object.getPrototypeOf([][Symbol.iterator]()); var sameProto = Object.getPrototypeOf(it) === arrayIteratorProto; var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.keys(); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + sameProto + ":" + it.next().value + ":" + it.next().value + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'keys:0:true:false:true:true:0:1:TypeError'
}

fn test_runtime_typed_array_every_surface_and_detached_validation() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "every"); var a = new Uint8Array([7, 8]); var seen = []; var ok = T.prototype.every.call(a, function(v, i, r) { seen.push(i + "-" + v + "-" + (r === a)); return true; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.every(function() { return true; }); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + ok + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'every:1:true:false:true:true:0-7-true,1-8-true:TypeError'
}

fn test_runtime_typed_array_every_visits_snapshot_after_resize_and_reflect_set() {
	source := 'var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var setOk = false; var result = sample.every(function(v, i) { if (i === 0) { setOk = Reflect.set(sample, 0, 9); buffer.resize(2); } seen.push(String(v)); return true; }); result + ":" + setOk + ":" + sample[0] + ":" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:9:0,0,undefined'
}

fn test_runtime_typed_array_some_surface_and_snapshot_after_resize() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "some"); var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var result = T.prototype.some.call(sample, function(v, i, r) { if (i === 0) buffer.resize(2); seen.push(String(v) + "-" + (r === sample)); return false; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.some(function() { return false; }); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + result + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'some:1:true:false:true:false:0-true,0-true,undefined-true:TypeError'
}

fn test_runtime_typed_array_for_each_surface_and_snapshot_after_resize() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "forEach"); var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var seen = []; var result = T.prototype.forEach.call(sample, function(v, i, r) { if (i === 0) buffer.resize(2); seen.push(String(v) + "-" + (r === sample)); }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.forEach(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + result + ":" + seen.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'forEach:1:true:false:true:undefined:0-true,0-true,undefined-true:TypeError'
}

fn test_runtime_typed_array_find_surface_and_detach_during_callback() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "find"); var sample = new Uint8Array(2); var loops = 0; var found = sample.find(function(v, i, r) { if (i === 0) $262.detachArrayBuffer(sample.buffer); loops++; return v === undefined; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.find(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + found + ":" + loops + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'find:1:true:false:true:undefined:2:TypeError'
}

fn test_runtime_typed_array_find_reads_values_written_after_rab_grow() {
	source := 'var out = []; [Uint8Array, Uint16Array, BigInt64Array].forEach(function(TA) { var bpe = TA.BYTES_PER_ELEMENT; var rab = new ArrayBuffer(4 * bpe, {maxByteLength: 8 * bpe}); var write = new TA(rab); var tracking = new TA(rab); rab.resize(6 * bpe); for (var i = 0; i < 4; i++) write[i] = typeof write[0] == "bigint" ? 0n : 0; write[4] = typeof write[0] == "bigint" ? 2n : 2; write[5] = typeof write[0] == "bigint" ? 4n : 4; out.push(String(tracking.find(function(n) { return n == 2 || n == 4; }))); }); out.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2,2,2'
}

fn test_runtime_typed_array_find_index_surface_and_rab_growth() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "findIndex"); var rab = new ArrayBuffer(4, {maxByteLength: 8}); var write = new Uint8Array(rab); var tracking = new Uint8Array(rab); rab.resize(6); write[4] = 2; var index = tracking.findIndex(function(n) { return n == 2; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.findIndex(function() {}); } catch (e) { caught = e.name; } d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + index + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'findIndex:1:true:false:true:4:TypeError'
}

fn test_runtime_typed_array_find_last_family_surface_rab_and_detach() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var fd = Object.getOwnPropertyDescriptor(T.prototype, "findLast"); var id = Object.getOwnPropertyDescriptor(T.prototype, "findLastIndex"); var rab = new ArrayBuffer(4, {maxByteLength: 8}); var write = new Uint8Array(rab); var tracking = new Uint8Array(rab); rab.resize(6); write[1] = 2; write[4] = 2; write[5] = 3; var value = tracking.findLast(function(n) { return n == 2; }); var index = tracking.findLastIndex(function(n) { return n == 2; }); var detached = new Uint8Array(1); $262.detachArrayBuffer(detached.buffer); var caught = ""; try { detached.findLast(function() {}); } catch (e) { caught = e.name; } var loops = 0; var sample = new Uint8Array(2); sample.findLast(function() { if (loops == 0) $262.detachArrayBuffer(sample.buffer); loops++; return false; }); fd.value.name + ":" + fd.value.length + ":" + fd.writable + ":" + fd.enumerable + ":" + fd.configurable + ":" + id.value.name + ":" + id.value.length + ":" + id.writable + ":" + id.enumerable + ":" + id.configurable + ":" + value + ":" + index + ":" + caught + ":" + loops;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'findLast:1:true:false:true:findLastIndex:1:true:false:true:2:4:TypeError:2'
}

fn test_runtime_typed_array_reduce_family_surface_resize_and_detach() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var rd = Object.getOwnPropertyDescriptor(T.prototype, "reduce"); var rr = Object.getOwnPropertyDescriptor(T.prototype, "reduceRight"); var rab = new ArrayBuffer(3, {maxByteLength: 3}); var sample = new Uint8Array(rab); sample[0] = 1; sample[1] = 2; sample[2] = 3; var seen = []; var value = sample.reduce(function(prev, next, index, array) { if (index == 0) rab.resize(2); seen.push(prev + "/" + String(next) + "/" + index + "/" + (array === sample)); return index; }, 9); rab.resize(3); sample[2] = 3; var rightSeen = []; var right = sample.reduceRight(function(prev, next, index) { rightSeen.push(prev + "/" + String(next) + "/" + index); return index; }, 8); var detached = new Uint8Array(2); var loops = 0; detached.reduce(function(prev, next) { if (loops == 0) $262.detachArrayBuffer(detached.buffer); loops++; return next; }, 0); rd.value.name + ":" + rd.value.length + ":" + rd.writable + ":" + rd.enumerable + ":" + rd.configurable + ":" + rr.value.name + ":" + rr.value.length + ":" + rr.writable + ":" + rr.enumerable + ":" + rr.configurable + ":" + value + ":" + seen.join(",") + ":" + right + ":" + rightSeen.join(",") + ":" + loops;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'reduce:1:true:false:true:reduceRight:1:true:false:true:2:9/1/0/true,0/2/1/true,1/undefined/2/true:0:8/3/2,2/2/1,1/1/0:2'
}

fn test_runtime_typed_array_to_locale_string_surface_and_primitive_dispatch() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var desc = Object.getOwnPropertyDescriptor(T.prototype, "toLocaleString"); var old = Number.prototype.toLocaleString; var calls = []; Number.prototype.toLocaleString = function () { calls.push(this.valueOf()); return "N" + calls.length; }; var out = new Int8Array([7, 8]).toLocaleString(); Number.prototype.toLocaleString = old; desc.value.name + ":" + desc.value.length + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable + ":" + out + ":" + calls.join("/");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'toLocaleString:0:true:false:true:N1,N2:7/8'
}

fn test_runtime_array_to_locale_string_call_observes_resizable_typed_array_shrink() {
	source := 'var rab = new ArrayBuffer(4, { maxByteLength: 8 }); var fixed = new Uint8Array(rab, 0, 4); var resizeAfter = 2; var old = Number.prototype.toLocaleString; Number.prototype.toLocaleString = function () { --resizeAfter; if (resizeAfter == 0) rab.resize(2); return old.call(this); }; var out = Array.prototype.toLocaleString.call(fixed); Number.prototype.toLocaleString = old; out + ":" + rab.byteLength + ":" + resizeAfter;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0,0,,:2:0'
}

fn test_runtime_array_to_locale_string_shrink_reads_constructor_bpe_in_callback() {
	source := 'var ctor = Uint8Array; var rab = new ArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, { maxByteLength: 8 * ctor.BYTES_PER_ELEMENT }); var fixed = new ctor(rab, 0, 4); var resizeAfter = 2; var old = Number.prototype.toLocaleString; Number.prototype.toLocaleString = function () { --resizeAfter; if (resizeAfter == 0) rab.resize(2 * ctor.BYTES_PER_ELEMENT); return old.call(this); }; var out = Array.prototype.toLocaleString.call(fixed); Number.prototype.toLocaleString = old; out + ":" + rab.byteLength + ":" + resizeAfter;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0,0,,:2:0'
}

fn test_runtime_array_to_locale_string_shrink_supports_typed_array_subclass_ctor() {
	source := 'var ctor = new Function("return class MyUint8Array extends Uint8Array {}")(); var rab = new ArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, { maxByteLength: 8 * ctor.BYTES_PER_ELEMENT }); var fixed = new ctor(rab, 0, 4); var resizeAfter = 2; var old = Number.prototype.toLocaleString; Number.prototype.toLocaleString = function () { --resizeAfter; if (resizeAfter == 0) rab.resize(2 * ctor.BYTES_PER_ELEMENT); return old.call(this); }; var out = Array.prototype.toLocaleString.call(fixed); Number.prototype.toLocaleString = old; out + ":" + rab.byteLength + ":" + resizeAfter + ":" + ctor.BYTES_PER_ELEMENT;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0,0,,:2:0:1'
}

fn test_runtime_typed_array_join_surface_and_resize_after_separator() {
	source := 'var T = Object.getPrototypeOf(Int8Array); var d = Object.getOwnPropertyDescriptor(T.prototype, "join"); var rab = new ArrayBuffer(3, {maxByteLength: 5}); var ta = new Int8Array(rab); var calls = 0; var sep = { toString: function(){ calls++; rab.resize(0); return "-"; } }; var out = ta.join(sep); var sample = new Uint8Array([1,2,3]); var detachSep = { toString: function(){ $262.detachArrayBuffer(sample.buffer); return ","; } }; var detached = sample.join(detachSep); d.value.name + ":" + d.value.length + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + calls + ":" + out + ":" + detached;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'join:1:true:false:true:1:--:,,'
}

fn test_runtime_typed_array_float_nan_and_default_sort_semantics() {
	result := run('var f64 = new Float64Array([NaN, undefined, 1]); var f32 = new Float32Array([NaN]); var i32 = new Int32Array([NaN]); var sorted = new Float64Array([NaN, 2, 1]).toSorted(); Number.isNaN(f64[0]) + ":" + Number.isNaN(f64[1]) + ":" + Number.isNaN(f32[0]) + ":" + i32[0] + ":" + sorted[0] + ":" + sorted[1] + ":" + Number.isNaN(sorted[2]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2:true'
}
