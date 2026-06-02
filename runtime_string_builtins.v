module veloscript_core

import math
import strings

fn (mut runtime Runtime) call_string_member(name string, base Value, args []Expr) !Value {
	if is_string_html_method(name) {
		return runtime.string_html_value(name, base.text, runtime.eval_argument_values(args)!)
	}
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
			start := clamp_string_search_offset(runtime.string_offset_number(args, 1, 0.0, false,
				false)!, base.text.len)
			return number_value(string_index_of(base.text, needle, start))
		}
		'lastIndexOf' {
			needle := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			from := clamp_string_search_offset(runtime.string_offset_number(args, 1, math.inf(1),
				true, true)!, base.text.len)
			return number_value(string_last_index_of(base.text, needle, from))
		}
		'includes' {
			needle := runtime.string_expr_search_arg(args, 0, 'includes')!
			if runtime.throwing {
				return undefined_value()
			}
			start := clamp_string_search_offset(runtime.string_offset_number(args, 1, 0.0, false,
				false)!, base.text.len)
			return bool_value(string_index_of(base.text, needle, start) >= 0)
		}
		'startsWith' {
			needle := runtime.string_expr_search_arg(args, 0, 'startsWith')!
			if runtime.throwing {
				return undefined_value()
			}
			start := clamp_string_search_offset(runtime.string_offset_number(args, 1, 0.0, false,
				false)!, base.text.len)
			return bool_value(string_starts_with(base.text, needle, start))
		}
		'endsWith' {
			needle := runtime.string_expr_search_arg(args, 0, 'endsWith')!
			if runtime.throwing {
				return undefined_value()
			}
			end := clamp_string_search_offset(runtime.string_offset_number(args, 1,
				f64(base.text.len), true, false)!, base.text.len)
			return bool_value(string_ends_with(base.text, needle, end))
		}
		'slice' {
			start := runtime.string_offset_number(args, 0, 0.0, false, false)!
			end := runtime.string_offset_number(args, 1, f64(base.text.len), true, false)!
			from := clamp_string_slice_offset(start, base.text.len)
			to := clamp_string_slice_offset(end, base.text.len)
			if to < from {
				return string_value('')
			}
			return runtime.guarded_string_value(base.text[from..to], 'String.prototype.slice')!
		}
		'substr' {
			return runtime.string_substr_value(base.text, runtime.eval_argument_values(args)!)!
		}
		'substring' {
			start := if args.len > 0 { int(runtime.eval_expr(args[0])!.number) } else { 0 }
			end := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { base.text.len }
			return runtime.guarded_string_value(substring_string(base.text, start, end),
				'String.prototype.substring')!
		}
		'localeCompare' {
			other := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
			return number_value(locale_compare_string(base.text, other))
		}
		'split' {
			return runtime.string_split(base, args)!
		}
		'repeat' {
			count := if args.len > 0 { string_integer_arg(runtime.eval_expr(args[0])!)! } else { 0 }
			if count < 0 {
				return error('repeat count must be non-negative')
			}
			runtime.guard_string_product_bytes(base.text.len, count, 'String.prototype.repeat')!
			return string_value(repeat_string(base.text, count))
		}
		'padStart' {
			target_len := if args.len > 0 {
				string_integer_arg(runtime.eval_expr(args[0])!)!
			} else {
				0
			}
			filler := runtime.string_pad_filler(args)!
			if target_len > string_utf16_len(base.text) && filler != '' {
				runtime.guard_string_product_bytes(max_int(1, filler.len), target_len,
					'String.prototype.padStart')!
			}
			return string_value(pad_string(base.text, target_len, filler, true))
		}
		'padEnd' {
			target_len := if args.len > 0 {
				string_integer_arg(runtime.eval_expr(args[0])!)!
			} else {
				0
			}
			filler := runtime.string_pad_filler(args)!
			if target_len > string_utf16_len(base.text) && filler != '' {
				runtime.guard_string_product_bytes(max_int(1, filler.len), target_len,
					'String.prototype.padEnd')!
			}
			return string_value(pad_string(base.text, target_len, filler, false))
		}
		'replaceAll' {
			pattern := if args.len > 0 {
				runtime.eval_expr(args[0])!
			} else {
				string_value('undefined')
			}
			replacement := if args.len > 1 {
				runtime.eval_expr(args[1])!
			} else {
				undefined_value()
			}
			custom := runtime.call_string_symbol_method(pattern, symbol_replace_value(), [
				base,
				replacement,
			])!
			if custom.handled {
				return custom.value
			}
			if pattern.kind == .regexp {
				if !pattern.flags.contains('g') {
					return error('String.prototype.replaceAll requires global RegExp')
				}
				re := compile_regexp(pattern)!
				matches := re.find_all(base.text)
				if matches.len == 0 {
					return string_value(base.text)
				}
				return string_value(runtime.replace_regexp_matches(base.text, matches, replacement,
					regexp_capture_group_names(pattern.text))!)
			}
			return string_value(runtime.replace_all_string_matches(base.text, pattern.display(),
				replacement)!)
		}
		'match' {
			return runtime.string_match(base, args)!
		}
		'matchAll' {
			return runtime.string_match_all(base, args)!
		}
		'search' {
			return runtime.string_search(base, args)!
		}
		'replace' {
			return runtime.string_replace(base, args)!
		}
		'concat' {
			values := runtime.eval_argument_values(args)!
			mut out := strings.new_builder(runtime_saturating_product(values.len + 1,
				max_int(base.text.len, 4), runtime_join_builder_max_capacity))
			out.write_string(base.text)
			mut total_len := base.text.len
			for value in values {
				part := runtime.to_js_string_value(value)!
				if runtime.throwing {
					return undefined_value()
				}
				total_len = runtime.guard_string_append_bytes(total_len, part.len,
					'String.prototype.concat')!
				out.write_string(part)
			}
			return string_value(out.str())
		}
		'toString', 'valueOf' {
			return string_value(base.text)
		}
		'trim' {
			return string_value(base.text.trim_space())
		}
		'trimStart', 'trimLeft' {
			return string_value(trim_string_start(base.text))
		}
		'trimEnd', 'trimRight' {
			return string_value(trim_string_end(base.text))
		}
		'toLowerCase', 'toLocaleLowerCase' {
			return string_value(base.text.to_lower())
		}
		'toUpperCase', 'toLocaleUpperCase' {
			return string_value(base.text.to_upper())
		}
		'isWellFormed' {
			return bool_value(true)
		}
		'toWellFormed' {
			return string_value(base.text)
		}
		else {
			return error('unsupported String.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) string_offset_number(args []Expr, index int, default_value f64, undefined_uses_default bool, nan_uses_default bool) !f64 {
	if args.len <= index {
		return default_value
	}
	value := runtime.eval_expr(args[index])!
	return runtime.string_to_integer_or_default(value, default_value, undefined_uses_default,
		nan_uses_default)!
}

fn clamp_string_search_offset(offset f64, length int) int {
	if is_nan_number(offset) || offset <= 0 {
		return 0
	}
	if !is_finite_number(offset) || offset >= f64(length) {
		return length
	}
	return int(offset)
}

fn clamp_string_slice_offset(offset f64, length int) int {
	if is_nan_number(offset) || offset == 0 {
		return 0
	}
	if !is_finite_number(offset) {
		return if offset < 0 { 0 } else { length }
	}
	if offset < 0 {
		adjusted := length + int(offset)
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if offset > f64(length) {
		return length
	}
	return int(offset)
}

fn substr_string(text string, start f64, count f64) string {
	if is_ascii_text(text) {
		from := clamp_string_substr_start(start, text.len)
		to := clamp_string_substr_end(from, count, text.len)
		if to <= from {
			return ''
		}
		return text[from..to]
	}
	units := utf16_code_units(text)
	from := clamp_string_substr_start(start, units.len)
	to := clamp_string_substr_end(from, count, units.len)
	if to <= from {
		return ''
	}
	return string_from_utf16_units(units[from..to])
}

fn clamp_string_substr_start(start f64, length int) int {
	if is_nan_number(start) || start == 0 {
		return 0
	}
	if !is_finite_number(start) {
		return if start < 0 { 0 } else { length }
	}
	if start < 0 {
		adjusted := length + int(start)
		if adjusted < 0 {
			return 0
		}
		return adjusted
	}
	if start >= f64(length) {
		return length
	}
	return int(start)
}

fn clamp_string_substr_end(from int, count f64, length int) int {
	if is_nan_number(count) || count <= 0 {
		return from
	}
	if !is_finite_number(count) || f64(from) + count >= f64(length) {
		return length
	}
	return from + int(count)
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

fn string_integer_arg(value Value) !int {
	number := to_number(value)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) {
		return error('string length must be finite')
	}
	return int(number)
}

fn (mut runtime Runtime) string_pad_filler(args []Expr) !string {
	if args.len < 2 {
		return ' '
	}
	value := runtime.eval_expr(args[1])!
	if value.kind == .undefined {
		return ' '
	}
	return to_js_string(value)
}

fn repeat_string(text string, count int) string {
	if count <= 0 || text == '' {
		return ''
	}
	mut out := strings.new_builder(text.len * count)
	for _ in 0 .. count {
		out.write_string(text)
	}
	return out.str()
}

fn pad_string(text string, target_len int, filler string, left bool) string {
	text_len := string_utf16_len(text)
	if target_len <= text_len || filler == '' {
		return text
	}
	padding := repeated_prefix(filler, target_len - text_len)
	if left {
		return padding + text
	}
	return text + padding
}

fn repeated_prefix(filler string, length int) string {
	if length <= 0 || filler == '' {
		return ''
	}
	runes := filler.runes()
	mut out := []rune{cap: length}
	mut units := 0
	for units < length {
		for ch in runes {
			ch_units := rune_utf16_len(ch)
			if units + ch_units > length {
				return out.string()
			}
			out << ch
			units += ch_units
			if units == length {
				return out.string()
			}
		}
	}
	return out.string()
}

fn string_utf16_len(text string) int {
	mut length := 0
	for ch in text.runes() {
		length += rune_utf16_len(ch)
	}
	return length
}

fn rune_utf16_len(ch rune) int {
	if int(ch) <= 0xffff {
		return 1
	}
	return 2
}

fn trim_string_start(text string) string {
	runes := text.runes()
	mut start := 0
	for start < runes.len && is_ecmascript_string_whitespace(runes[start]) {
		start++
	}
	if start == 0 {
		return text
	}
	return runes[start..].string()
}

fn trim_string_end(text string) string {
	runes := text.runes()
	mut end := runes.len
	for end > 0 && is_ecmascript_string_whitespace(runes[end - 1]) {
		end--
	}
	if end == runes.len {
		return text
	}
	return runes[..end].string()
}

fn is_ecmascript_string_whitespace(ch rune) bool {
	code := int(ch)
	return match code {
		0x0009, 0x000a, 0x000b, 0x000c, 0x000d, 0x0020, 0x00a0, 0x1680, 0x2028, 0x2029, 0x202f,
		0x205f, 0x3000, 0xfeff {
			true
		}
		else {
			code >= 0x2000 && code <= 0x200a
		}
	}
}
