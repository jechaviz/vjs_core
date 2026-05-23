module veloscript_core

fn test_runtime_annex_b_escape_unescape_globals() {
	source := 'escape("AZaz09@*_+-./ ") + ":" + escape(String.fromCharCode(0x1234)) + ":" + escape("\\u{10401}") + ":" + unescape("%41%20%2F%u0042%ZZ%u00") + ":" + unescape(1n) + ":" + unescape(-1n);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AZaz09@*_+-./%20:%u1234:%uD801%uDC01:A /B%ZZ%u00:1:-1'
}
