module veloscript_core

import strings

struct RegExpClassAtom {
	text   string
	single bool
}

fn regexp_annex_b_class_range_unions(pattern string, flags string) string {
	if flags.contains('u') || flags.contains('v') {
		return pattern
	}
	mut out := strings.new_builder(pattern.len)
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if ch == `\\` {
			next := if index + 1 < pattern.len { index + 2 } else { index + 1 }
			out.write_string(pattern[index..next])
			index = next
			continue
		}
		if ch == `[` {
			end := regexp_class_end(pattern, index + 1)
			if end < 0 {
				out.write_u8(ch)
				index++
				continue
			}
			out.write_u8(ch)
			out.write_string(regexp_annex_b_class_range_union_content(pattern[index + 1..end]))
			out.write_u8(`]`)
			index = end + 1
			continue
		}
		out.write_u8(ch)
		index++
	}
	return out.str()
}

fn regexp_class_end(pattern string, start int) int {
	mut index := start
	for index < pattern.len {
		if pattern[index] == `\\` {
			index += if index + 1 < pattern.len { 2 } else { 1 }
			continue
		}
		if pattern[index] == `]` {
			return index
		}
		index++
	}
	return -1
}

fn regexp_annex_b_class_range_union_content(content string) string {
	atoms := regexp_class_atoms(content)
	mut out := strings.new_builder(content.len)
	mut add_dash := false
	mut index := 0
	for index < atoms.len {
		if index + 2 < atoms.len && atoms[index + 1].text == '-'
			&& (!atoms[index].single || !atoms[index + 2].single) {
			out.write_string(regexp_class_union_atom_text(atoms[index]))
			out.write_string(regexp_class_union_atom_text(atoms[index + 2]))
			add_dash = true
			index += 3
			continue
		}
		out.write_string(atoms[index].text)
		index++
	}
	if add_dash {
		out.write_u8(`-`)
	}
	return out.str()
}

fn regexp_class_atoms(content string) []RegExpClassAtom {
	mut atoms := []RegExpClassAtom{}
	mut index := 0
	for index < content.len {
		if content[index] == `\\` && index + 1 < content.len {
			escape := content[index + 1]
			atoms << RegExpClassAtom{
				text:   content[index..index + 2]
				single: regexp_class_escape_is_single(escape)
			}
			index += 2
			continue
		}
		atoms << RegExpClassAtom{
			text:   content[index].ascii_str()
			single: true
		}
		index++
	}
	return atoms
}

fn regexp_class_union_atom_text(atom RegExpClassAtom) string {
	return match atom.text {
		r'\d' { '0-9' }
		r'\s' { [u8(` `), 0x09, 0x0a, 0x0b, 0x0c, 0x0d].bytestr() }
		r'\w' { 'A-Za-z0-9_' }
		else { atom.text }
	}
}

fn regexp_class_escape_is_single(ch u8) bool {
	return ch !in [`d`, `D`, `s`, `S`, `w`, `W`, `p`, `P`]
}
