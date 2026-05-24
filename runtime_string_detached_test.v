module veloscript_core

fn test_runtime_string_search_and_slice_methods_are_detachable() {
	source := 'var p = String.prototype; var s = "Veloscript"; p.charAt.call(s, 0) + ":" + p.charCodeAt.call(s, 0) + ":" + p.codePointAt.call(s, 0) + ":" + p.at.call(s, -1) + ":" + p.indexOf.call(s, "script") + ":" + p.lastIndexOf.call("ababa", "ba") + ":" + p.includes.call(s, "lo") + ":" + p.startsWith.call(s, "V") + ":" + p.endsWith.call(s, "pt") + ":" + p.slice.call(s, 4) + ":" + p.substring.call(s, 4, 10);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'V:86:86:t:4:3:true:true:true:script:script'
}

fn test_runtime_string_format_methods_are_detachable() {
	source := 'var p = String.prototype; p.concat.call("V", "elo", "script") + ":" + p.trim.call("  x  ") + ":" + p.trimStart.call("  x") + ":" + p.trimEnd.call("x  ") + ":" + p.toUpperCase.call("vs") + ":" + p.toLowerCase.call("VS") + ":" + p.localeCompare.call("a", "b") + ":" + p.isWellFormed.call("ok") + ":" + p.toWellFormed.call("ok");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Veloscript:x:x:x:VS:vs:-1:true:ok'
}
