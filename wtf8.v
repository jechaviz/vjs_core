module vjs_core

// wtf8.v - JavaScript strings are sequences of UTF-16 code units, so a lone surrogate (U+D800..U+DFFF)
// is a legal string element. The engine stores strings as UTF-8 and encodes such a unit with the
// generalized three-byte form (WTF-8). The standard library's utf32_to_str now replaces a surrogate
// with U+FFFD, which silently turns every lone surrogate into U+FFFD, so the engine encodes through
// this function instead.

fn utf32_to_wtf8(code u32) string {
	if code >= 0xd800 && code <= 0xdfff {
		return [u8(0xe0 | (code >> 12)), u8(0x80 | ((code >> 6) & 0x3f)), u8(0x80 | (code & 0x3f))].bytestr()
	}
	return utf32_to_str(code)
}

// wtf8_runes decodes engine strings: like string.runes(), but the three-byte form of a lone
// surrogate (0xED 0xA0..0xBF 0x80..0xBF) decodes to that surrogate instead of three U+FFFD.
fn wtf8_runes(text string) []rune {
	mut out := []rune{cap: text.len}
	mut index := 0
	for index < text.len {
		lead := text[index]
		if lead == 0xed && index + 2 < text.len && text[index + 1] >= 0xa0 && text[index + 1] <= 0xbf
			&& text[index + 2] >= 0x80 && text[index + 2] <= 0xbf {
			out << rune(0xd000 | (int(text[index + 1] & 0x3f) << 6) | int(text[index + 2] & 0x3f))
			index += 3
			continue
		}
		width := if lead < 0x80 { 1 } else if lead >= 0xf0 { 4 } else if lead >= 0xe0 { 3 } else if lead >= 0xc0 { 2 } else { 1 }
		end := if index + width > text.len { text.len } else { index + width }
		out << text[index..end].runes()
		index = end
	}
	return out
}
