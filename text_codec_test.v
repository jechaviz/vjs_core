module vjs_core

fn test_text_encoder_decoder() {
	r := eval(EvalRequest{
		source: "var enc = new TextEncoder(); var bytes = enc.encode('Aé'); var dec = new TextDecoder(); var back = dec.decode(bytes); document.title = bytes.length + '|' + bytes[0] + '|' + bytes[1] + '|' + bytes[2] + '|' + back;"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut t := ''
	for op in r.ops {
		if op.kind == .set_title {
			t = op.value
		}
	}
	// 'Aé' UTF-8 = 0x41, 0xC3, 0xA9 -> 3 bytes [65,195,169], decode round-trips
	assert t == '3|65|195|169|Aé', t
}
