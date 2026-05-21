module veloscript_core

fn (mut runtime Runtime) call_string_member(name string, base Value, args []Expr) !Value {
	match name {
		'charAt' {
			index := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			if index < 0 || index >= base.text.len {
				return string_value('')
			}
			return string_value(base.text[index].ascii_str())
		}
		'charCodeAt' {
			index := runtime.string_code_unit_index_arg(args)!
			units := utf16_code_units(base.text)
			if index < 0 || index >= units.len {
				return nan_value()
			}
			return number_value(units[index])
		}
		'codePointAt' {
			index := runtime.string_code_unit_index_arg(args)!
			units := utf16_code_units(base.text)
			if index < 0 || index >= units.len {
				return undefined_value()
			}
			return number_value(utf16_code_point_at(units, index))
		}
		'at' {
			index := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			real_index := relative_index(index, base.text.len)
			if real_index < 0 || real_index >= base.text.len {
				return undefined_value()
			}
			return string_value(base.text[real_index].ascii_str())
		}
		'indexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return number_value(string_index_of(base.text, needle, start))
		}
		'lastIndexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			from := if args.len > 1 {
				int(runtime.eval_expr(args[1])!.number)
			} else {
				base.text.len
			}
			return number_value(string_last_index_of(base.text, needle, from))
		}
		'includes' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return bool_value(string_index_of(base.text, needle, start) >= 0)
		}
		'startsWith' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			start := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
			return bool_value(string_starts_with(base.text, needle, start))
		}
		'endsWith' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			return bool_value(string_ends_with(base.text, needle, end))
		}
		'slice' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			from := clamp_index(start, base.text.len)
			to := clamp_index(end, base.text.len)
			if to < from {
				return string_value('')
			}
			return string_value(base.text[from..to])
		}
		'substring' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			return string_value(substring_string(base.text, start, end))
		}
		'localeCompare' {
			other := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			return number_value(locale_compare_string(base.text, other))
		}
		'split' {
			return runtime.string_split(base, args)!
		}
		'repeat' {
			count := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			if count < 0 {
				return error('repeat count must be non-negative')
			}
			return string_value(repeat_string(base.text, count))
		}
		'padStart' {
			target_len := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			filler := if args.len > 1 { runtime.eval_expr(args[1])!.display() } else { ' ' }
			return string_value(pad_string(base.text, target_len, filler, true))
		}
		'padEnd' {
			target_len := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			filler := if args.len > 1 { runtime.eval_expr(args[1])!.display() } else { ' ' }
			return string_value(pad_string(base.text, target_len, filler, false))
		}
		'replaceAll' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			replacement := if args.len > 1 {
				runtime.eval_expr(args[1])!.display()
			} else {
				'undefined'
			}
			return string_value(replace_all_string(base.text, needle, replacement))
		}
		'match' {
			return runtime.string_match(base, args)!
		}
		'search' {
			return runtime.string_search(base, args)!
		}
		'replace' {
			return runtime.string_replace(base, args)!
		}
		'concat' {
			mut text := base.text
			for value in runtime.eval_argument_values(args)! {
				text += value.display()
			}
			return string_value(text)
		}
		'toString', 'valueOf' {
			return string_value(base.text)
		}
		'trim' {
			return string_value(base.text.trim_space())
		}
		'trimStart', 'trimLeft' {
			return string_value(base.text.trim_left(' \t\r\n'))
		}
		'trimEnd', 'trimRight' {
			return string_value(base.text.trim_right(' \t\r\n'))
		}
		'toLowerCase' {
			return string_value(base.text.to_lower())
		}
		'toUpperCase' {
			return string_value(base.text.to_upper())
		}
		else {
			return error('unsupported String.prototype.${name}')
		}
	}
}

fn string_index_of(text string, needle string, start int) f64 {
	from := clamp_index(start, text.len)
	if needle == '' {
		return from
	}
	index := text[from..].index(needle) or { return -1.0 }
	return f64(from + index)
}

fn string_last_index_of(text string, needle string, from int) f64 {
	mut end := clamp_index(from, text.len)
	if needle == '' {
		return end
	}
	if needle.len > text.len {
		return -1.0
	}
	for end >= 0 {
		if end + needle.len <= text.len && text[end..end + needle.len] == needle {
			return f64(end)
		}
		if end == 0 {
			break
		}
		end--
	}
	return -1.0
}

fn string_starts_with(text string, needle string, start int) bool {
	from := clamp_index(start, text.len)
	return from + needle.len <= text.len && text[from..from + needle.len] == needle
}

fn string_ends_with(text string, needle string, end int) bool {
	to := clamp_index(end, text.len)
	return to - needle.len >= 0 && text[to - needle.len..to] == needle
}

fn substring_string(text string, start int, end int) string {
	mut from := clamp_substring_index(start, text.len)
	mut to := clamp_substring_index(end, text.len)
	if from > to {
		from, to = to, from
	}
	return text[from..to]
}

fn clamp_substring_index(value int, length int) int {
	if value < 0 {
		return 0
	}
	if value > length {
		return length
	}
	return value
}

fn locale_compare_string(left string, right string) f64 {
	if left == right {
		return 0.0
	}
	limit := if left.len < right.len { left.len } else { right.len }
	for index in 0 .. limit {
		if left[index] < right[index] {
			return -1.0
		}
		if left[index] > right[index] {
			return 1.0
		}
	}
	if left.len < right.len {
		return -1.0
	}
	return 1.0
}

fn repeat_string(text string, count int) string {
	mut out := ''
	for _ in 0 .. count {
		out += text
	}
	return out
}

fn pad_string(text string, target_len int, filler string, left bool) string {
	if target_len <= text.len || filler == '' {
		return text
	}
	padding := repeated_prefix(filler, target_len - text.len)
	if left {
		return padding + text
	}
	return text + padding
}

fn repeated_prefix(filler string, length int) string {
	mut out := ''
	for out.len < length {
		out += filler
	}
	if out.len > length {
		return out[..length]
	}
	return out
}

fn replace_all_string(text string, needle string, replacement string) string {
	if needle == '' {
		return text
	}
	mut out := ''
	mut offset := 0
	for offset < text.len {
		index := text[offset..].index(needle) or {
			out += text[offset..]
			return out
		}
		absolute := offset + index
		out += text[offset..absolute] + replacement
		offset = absolute + needle.len
	}
	return out
}
