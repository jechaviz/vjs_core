module veloscript_core

fn test_runtime_array_every_tracks_resizable_typed_array_shrink() {
	source := 'var buffer = new ArrayBuffer(3, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var result = Array.prototype.every.call(sample, function(element, index) { if (index === 0) buffer.resize(2); elements.push(String(element)); return true; }); result + ":" + elements.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,0:2'
}

fn test_runtime_array_fill_call_updates_resizable_typed_array_buffer() {
	source := 'var buffer = new ArrayBuffer(4, {maxByteLength: 8}); var sample = new Uint8Array(buffer); Array.prototype.fill.call(sample, 7, 1, 3); Array.from(new Uint8Array(buffer)).join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '0,7,7,0'
}

fn test_runtime_array_every_snapshots_typed_array_length_before_growth() {
	source := 'var buffer = new ArrayBuffer(2, {maxByteLength: 4}); var sample = new Uint8Array(buffer); var elements = []; var result = Array.prototype.every.call(sample, function(element, index) { if (index === 0) buffer.resize(4); elements.push(String(element)); return true; }); result + ":" + elements.join(",") + ":" + sample.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,0:4'
}

fn test_runtime_array_every_sparse_array_skips_large_holes() {
	source := 'var arr = [0, 1, true, null, new Object(), "five"]; arr[999999] = -6.6; var seen = []; var result = arr.every(function(value, index, object) { seen.push(index); return arguments.length === 3 && object === arr; }); result + ":" + seen.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,1,2,3,4,5,999999'
}

fn test_runtime_array_every_resizable_buffer_growth_snapshots_length() {
	source := 'function cb(n) { values.push(n); if (values.length == resizeAfter) rab.resize(resizeTo); return true; } var rab = new ArrayBuffer(4, {maxByteLength: 8}); var w = new Uint8Array(rab); for (var i = 0; i < 4; i++) w[i] = 2 * i; var resizeAfter = 2; var resizeTo = 5; var values = []; var fixed = new Uint8Array(rab, 0, 4); var a = Array.prototype.every.call(fixed, cb) + ":" + values.join(","); values = []; var tracking = new Uint8Array(rab, 0); var b = Array.prototype.every.call(tracking, cb) + ":" + values.join(","); a + "|" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,2,4,6|true:0,2,4,6,0'
}

fn test_runtime_array_every_resizable_buffer_growth_dynamic_constructor() {
	source := 'function cb(n) { values.push(n); if (values.length == resizeAfter) rab.resize(resizeTo); return true; } var TA = Uint8Array; var rab = new ArrayBuffer(4 * TA.BYTES_PER_ELEMENT, {maxByteLength: 8 * TA.BYTES_PER_ELEMENT}); var w = new TA(rab); for (var i = 0; i < 4; i++) w[i] = 2 * i; var resizeAfter = 2; var resizeTo = 5 * TA.BYTES_PER_ELEMENT; var values = []; var fixed = new TA(rab, 0, 4); var a = Array.prototype.every.call(fixed, cb) + ":" + values.join(","); rab = new ArrayBuffer(4 * TA.BYTES_PER_ELEMENT, {maxByteLength: 8 * TA.BYTES_PER_ELEMENT}); w = new TA(rab); for (var j = 0; j < 4; j++) w[j] = 2 * j; values = []; var tracking = new TA(rab, 0); var b = Array.prototype.every.call(tracking, cb) + ":" + values.join(","); a + "|" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:0,2,4,6|true:0,2,4,6'
}

fn test_runtime_array_every_resizable_buffer_growth_let_closure() {
	source := 'let values; let rab; let resizeAfter; let resizeTo; function cb(n) { values.push(n); if (values.length == resizeAfter) rab.resize(resizeTo); return true; } let TA = Uint8Array; rab = new ArrayBuffer(4 * TA.BYTES_PER_ELEMENT, {maxByteLength: 8 * TA.BYTES_PER_ELEMENT}); let w = new TA(rab); for (let i = 0; i < 4; i++) w[i] = 2 * i; resizeAfter = 2; resizeTo = 5 * TA.BYTES_PER_ELEMENT; values = []; let fixed = new TA(rab, 0, 4); Array.prototype.every.call(fixed, cb); values.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '0,2,4,6'
}

fn test_runtime_array_every_resizable_bigint_buffer_growth_converts_callback_values() {
	source := 'function cb(n) { values.push(typeof n == "bigint" ? Number(n) : n); if (values.length == 2) rab.resize(5 * TA.BYTES_PER_ELEMENT); return true; } var TA = BigInt64Array; var rab = new ArrayBuffer(4 * TA.BYTES_PER_ELEMENT, {maxByteLength: 8 * TA.BYTES_PER_ELEMENT}); var w = new TA(rab); for (var i = 0; i < 4; i++) w[i] = BigInt(i * 2); var values = []; var fixed = new TA(rab, 0, 4); Array.prototype.every.call(fixed, cb); values.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '0,2,4,6'
}

fn test_runtime_array_every_dynamic_constructor_from_for_of_binding() {
	source := 'let values; let rab; let resizeAfter; let resizeTo; function cb(n) { values.push(n); if (values.length == resizeAfter) rab.resize(resizeTo); return true; } for (let ctor of [Uint8Array]) { rab = new ArrayBuffer(4 * ctor.BYTES_PER_ELEMENT, {maxByteLength: 8 * ctor.BYTES_PER_ELEMENT}); let w = new ctor(rab); for (let i = 0; i < 4; i++) w[i] = 2 * i; values = []; resizeAfter = 2; resizeTo = 5 * ctor.BYTES_PER_ELEMENT; let fixed = new ctor(rab, 0, 4); Array.prototype.every.call(fixed, cb); } values.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == '0,2,4,6'
}

fn test_runtime_array_every_resizable_buffer_zero_then_grow_reads_live_bytes() {
	source := [
		'function div3(n) { return Number(n) % 3 == 0; }',
		'var ctor = Uint8Array;',
		'var rab = new ArrayBuffer(4, {maxByteLength: 8});',
		'var fixed = new ctor(rab, 0, 4);',
		'var tracking = new ctor(rab, 0);',
		'var offset = new ctor(rab, 2);',
		'var writer = new ctor(rab);',
		'for (var i = 0; i < 4; i++) writer[i] = 2 * i;',
		'rab.resize(0);',
		'var zero = [Array.prototype.every.call(fixed, div3), Array.prototype.every.call(tracking, div3), Array.prototype.every.call(offset, div3)].join(":");',
		'rab.resize(6);',
		'for (var j = 0; j < 6; j++) writer[j] = 2 * j;',
		'var grown = new ctor(rab);',
		'var checks = [Array.prototype.every.call(fixed, div3), Array.prototype.every.call(tracking, div3), Array.prototype.every.call(offset, div3)].join(":");',
		'zero + "/" + checks + "/" + grown.join("-");',
	].join(' ')
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:true:true/false:false:false/0-2-4-6-8-10', result.value.display()
}

fn test_runtime_array_every_length_coercion_does_not_replace_call_receiver() {
	source := 'var touched = false; var obj = {0: 12, 1: 11, length: {toString: function() { touched = true; return "2"; }}}; function above10(v) { return v > 10; } function above11(v) { return v > 11; } var first = Array.prototype.every.call(obj, above10); var second = Array.prototype.every.call(obj, above11); first + ":" + second + ":" + obj[1] + ":" + typeof obj.length + ":" + touched;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.report()
	assert result.value.display() == 'true:false:11:object:true'
}
