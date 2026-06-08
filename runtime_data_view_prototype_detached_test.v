module veloscript_core

fn test_runtime_data_view_prototype_getters_and_reads_are_detachable() {
	source := 'var b = new ArrayBuffer(4); var v = new DataView(b); v.setUint8(0, 1); v.setUint8(1, 2); v.setUint8(2, 3); v.setUint8(3, 4); var p = DataView.prototype; typeof p.getUint8 + ":" + typeof p.getUint16 + ":" + p.getUint8.call(v, 2) + ":" + p.getUint16.call(v, 0) + ":" + p.getUint16.call(v, 0, true) + ":" + Object.getOwnPropertyDescriptor(p, "byteLength").get.call(v) + ":" + (Object.getOwnPropertyDescriptor(p, "buffer").get.call(v) === b);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:3:258:513:4:true'
}

fn test_runtime_data_view_prototype_buffer_accessor_is_configurable() {
	source := 'var p = DataView.prototype; var d = Object.getOwnPropertyDescriptor(p, "buffer"); var before = Object.prototype.hasOwnProperty.call(p, "buffer"); var deleted = delete p.buffer; var after = Object.prototype.hasOwnProperty.call(p, "buffer"); typeof d.get + ":" + d.set + ":" + d.enumerable + ":" + d.configurable + ":" + before + ":" + deleted + ":" + after;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:undefined:false:true:true:true:false'
}
