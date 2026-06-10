module veloscript_core

fn regexp_pattern_has_syntax_error(pattern string, flags string) bool {
	return regexp_has_duplicate_named_group_same_alternative(pattern)
		|| regexp_has_invalid_quantifier_range(pattern)
		|| regexp_has_invalid_unicode_escape(pattern, flags)
		|| regexp_has_invalid_unicode_backreference(pattern, flags)
}

fn regexp_has_duplicate_named_group_same_alternative(pattern string) bool {
	mut names := map[string]bool{}
	mut escaped := false
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if escaped {
			escaped = false
			index++
			continue
		}
		if ch == `\\` {
			escaped = true
			index++
			continue
		}
		if ch == `[` {
			in_class = true
			index++
			continue
		}
		if ch == `]` {
			in_class = false
			index++
			continue
		}
		if !in_class && ch == `|` {
			names.clear()
			index++
			continue
		}
		if regexp_named_group_starts(pattern, index, in_class) {
			mut end := index + 3
			for end < pattern.len && pattern[end] != `>` {
				end++
			}
			if end >= pattern.len {
				index++
				continue
			}
			name := pattern[index + 3..end]
			if names[name] {
				return true
			}
			names[name] = true
			index = end + 1
			continue
		}
		index++
	}
	return false
}

fn regexp_named_group_starts(pattern string, index int, in_class bool) bool {
	return !in_class && index + 3 < pattern.len && pattern[index..index + 3] == '(?<'
		&& pattern[index + 3] != `=` && pattern[index + 3] != `!`
}

fn regexp_has_invalid_quantifier_range(pattern string) bool {
	mut escaped := false
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if escaped {
			escaped = false
			index++
			continue
		}
		if ch == `\\` {
			escaped = true
			index++
			continue
		}
		if ch == `[` {
			in_class = true
			index++
			continue
		}
		if ch == `]` {
			in_class = false
			index++
			continue
		}
		if !in_class && ch == `{` {
			end := regexp_quantifier_end(pattern, index + 1)
			if end > index && regexp_quantifier_min_gt_max(pattern[index + 1..end]) {
				return true
			}
		}
		index++
	}
	return false
}

fn regexp_quantifier_end(pattern string, start int) int {
	mut index := start
	for index < pattern.len {
		ch := pattern[index]
		if ch == `}` {
			return index
		}
		if ch != `,` && (ch < `0` || ch > `9`) {
			return -1
		}
		index++
	}
	return -1
}

fn regexp_quantifier_min_gt_max(text string) bool {
	if !text.contains(',') {
		return false
	}
	parts := text.split(',')
	if parts.len != 2 || parts[0] == '' || parts[1] == '' {
		return false
	}
	return parts[0].int() > parts[1].int()
}

fn regexp_has_invalid_unicode_escape(pattern string, flags string) bool {
	if !flags.contains('u') && !flags.contains('v') {
		return false
	}
	mut index := 0
	for index < pattern.len {
		if pattern[index] != `\\` {
			index++
			continue
		}
		if index + 1 >= pattern.len {
			return true
		}
		next := pattern[index + 1]
		if next == `x` {
			if !regexp_has_hex_escape_digits(pattern, index + 2, 2) {
				return true
			}
			index += 4
			continue
		}
		if next == `u` {
			if index + 2 < pattern.len && pattern[index + 2] == `{` {
				_, next_index := regexp_unicode_braced_code(pattern, index + 3) or { return true }
				index = next_index
				continue
			}
			if !regexp_has_hex_escape_digits(pattern, index + 2, 4) {
				return true
			}
			index += 6
			continue
		}
		index += 2
	}
	return false
}

fn regexp_has_invalid_unicode_backreference(pattern string, flags string) bool {
	if !flags.contains('u') {
		return false
	}
	captures := regexp_capture_group_count(pattern)
	mut escaped := false
	mut in_class := false
	for ch in pattern {
		if escaped {
			escaped = false
			if !in_class && ch >= `1` && ch <= `9` && int(ch - `0`) > captures {
				return true
			}
			continue
		}
		if ch == `\\` {
			escaped = true
			continue
		}
		if ch == `[` {
			in_class = true
		} else if ch == `]` {
			in_class = false
		}
	}
	return false
}

fn regexp_capture_group_count(pattern string) int {
	mut count := 0
	mut escaped := false
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if escaped {
			escaped = false
			index++
			continue
		}
		if ch == `\\` {
			escaped = true
			index++
			continue
		}
		if ch == `[` {
			in_class = true
			index++
			continue
		}
		if ch == `]` {
			in_class = false
			index++
			continue
		}
		if !in_class && ch == `(` && regexp_is_capturing_group(pattern, index) {
			count++
		}
		index++
	}
	return count
}

fn regexp_is_capturing_group(pattern string, index int) bool {
	if index + 1 >= pattern.len || pattern[index + 1] != `?` {
		return true
	}
	if index + 2 >= pattern.len {
		return false
	}
	if pattern[index + 2] == `<` {
		return index + 3 < pattern.len && pattern[index + 3] != `=` && pattern[index + 3] != `!`
	}
	return false
}
