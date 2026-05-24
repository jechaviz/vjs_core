module veloscript_core

fn test_runtime_regexp_prototype_methods_are_exposed_and_detachable() {
	source := 'var p = RegExp.prototype; var r = /b+/g; var m = p.exec.call(r, "abbc"); typeof p.exec + ":" + typeof p.test + ":" + typeof p.toString + ":" + m[0] + ":" + m.index + ":" + p.test.call(/z/, "abc") + ":" + p.toString.call(/a+/i);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:bb:1:false:/a+/i'
}
