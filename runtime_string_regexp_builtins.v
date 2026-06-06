module veloscript_core

import regex.pcre
import strings

struct RegExpMatchSnapshot {
	text   string
	start  int
	end    int
	groups []string
}

fn (mut runtime Runtime) string_match(base Value, args []Expr) !Value {
	return runtime.string_match_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_match_values(base Value, values []Value) !Value {
	pattern := if values.len > 0 { values[0] } else { regexp_value('', '') }
	custom := runtime.call_string_symbol_method(pattern, symbol_match_value(), [base])!
	if custom.handled {
		return custom.value
	}
	if pattern.kind == .regexp {
		regexp_custom := regexp_annex_b_custom_exec_value(pattern, base.text)
		if regexp_custom.handled {
			return regexp_custom.value
		}
		re := compile_regexp(pattern)!
		if pattern.flags.contains('g') {
			return regexp_global_match_array(regexp_find_all_matches(re, base.text))
		}
		matched := re.find(base.text) or { return null_value() }
		return regexp_match_array(regexp_snapshot_match(matched), base.text,
			pattern.flags.contains('d'), pattern.text)
	}
	needle := runtime.to_js_string_value(pattern)!
	if runtime.throwing {
		return undefined_value()
	}
	if string_index_of(base.text, needle, 0) < 0 {
		return null_value()
	}
	return array_value([string_value(needle)])
}

fn (mut runtime Runtime) string_match_all(base Value, args []Expr) !Value {
	return runtime.string_match_all_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_match_all_values(base Value, values []Value) !Value {
	pattern := if values.len > 0 { values[0] } else { regexp_value('', 'g') }
	custom := runtime.call_string_symbol_method(pattern, symbol_match_all_value(), [
		base,
	])!
	if custom.handled {
		return custom.value
	}
	if pattern.kind == .regexp {
		if !pattern.flags.contains('g') {
			return error('String.prototype.matchAll requires global RegExp')
		}
		re := compile_regexp(pattern)!
		return regexp_match_all_array(regexp_find_all_matches(re, base.text), base.text, pattern.text,
			pattern.flags.contains('d'))
	}
	needle := runtime.to_js_string_value(pattern)!
	if runtime.throwing {
		return undefined_value()
	}
	if needle == '' {
		return regexp_match_all_empty_string(base.text)
	}
	return literal_match_all_array(base.text, needle)
}

fn (mut runtime Runtime) string_search(base Value, args []Expr) !Value {
	return runtime.string_search_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_search_values(base Value, values []Value) !Value {
	pattern := if values.len > 0 { values[0] } else { regexp_value('', '') }
	custom := runtime.call_string_symbol_method(pattern, symbol_search_value(), [base])!
	if custom.handled {
		return custom.value
	}
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
		matched := re.find(base.text) or { return number_value(-1) }
		return number_value(matched.start)
	}
	needle := runtime.to_js_string_value(pattern)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(string_index_of(base.text, needle, 0))
}

fn (mut runtime Runtime) string_replace(base Value, args []Expr) !Value {
	return runtime.string_replace_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_replace_values(base Value, values []Value) !Value {
	pattern := if values.len > 0 { values[0] } else { string_value('undefined') }
	replacement := if values.len > 1 { values[1] } else { undefined_value() }
	custom := runtime.call_string_symbol_method(pattern, symbol_replace_value(), [
		base,
		replacement,
	])!
	if custom.handled {
		return custom.value
	}
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
		group_names := regexp_capture_group_names(pattern.text)
		if pattern.flags.contains('g') {
			matches := regexp_find_all_matches(re, base.text)
			if matches.len == 0 {
				return string_value(base.text)
			}
			return string_value(runtime.replace_regexp_matches(base.text, matches, replacement,
				group_names)!)
		}
		matched := re.find(base.text) or { return string_value(base.text) }
		return string_value(runtime.replace_match(base.text, matched.start, matched.end,
			matched.text, matched.groups, group_names, replacement)!)
	}
	needle := runtime.to_js_string_value(pattern)!
	if runtime.throwing {
		return undefined_value()
	}
	index := string_index_of(base.text, needle, 0)
	if index < 0 {
		return string_value(base.text)
	}
	start := int(index)
	return string_value(runtime.replace_match(base.text, start, start + needle.len, needle, [], [],
		replacement)!)
}

fn (mut runtime Runtime) string_replace_all_values(base Value, values []Value) !Value {
	pattern := if values.len > 0 { values[0] } else { string_value('undefined') }
	replacement := if values.len > 1 { values[1] } else { undefined_value() }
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
		matches := regexp_find_all_matches(re, base.text)
		if matches.len == 0 {
			return string_value(base.text)
		}
		return string_value(runtime.replace_regexp_matches(base.text, matches, replacement,
			regexp_capture_group_names(pattern.text))!)
	}
	needle := runtime.to_js_string_value(pattern)!
	if runtime.throwing {
		return undefined_value()
	}
	return string_value(runtime.replace_all_string_matches(base.text, needle, replacement)!)
}

fn regexp_match_array(matched RegExpMatchSnapshot, input string, has_indices bool, pattern string) Value {
	mut items := [string_value(matched.text)]
	for group in matched.groups {
		items << string_value(group)
	}
	group_names := regexp_capture_group_names(pattern)
	mut fields := {
		'index':  number_value(matched.start)
		'input':  string_value(input)
		'groups': regexp_named_groups(matched.groups, group_names)
	}
	if has_indices {
		fields['indices'] = regexp_match_indices(matched, input, group_names)
	}
	return array_value_with_fields(items, fields)
}

fn regexp_global_match_array(matches []RegExpMatchSnapshot) Value {
	if matches.len == 0 {
		return null_value()
	}
	mut items := []Value{cap: matches.len}
	for matched in matches {
		items << string_value(matched.text)
	}
	return array_value(items)
}

fn regexp_find_all_matches(re &pcre.Regex, text string) []RegExpMatchSnapshot {
	mut matches := []RegExpMatchSnapshot{}
	mut index := 0
	for index <= text.len {
		matched := re.find_from(text, index) or { break }
		matches << regexp_snapshot_match(matched)
		index = if matched.end > index { matched.end } else { index + 1 }
	}
	return matches
}

fn regexp_snapshot_match(matched pcre.Match) RegExpMatchSnapshot {
	return RegExpMatchSnapshot{
		text:   matched.text.clone()
		start:  matched.start
		end:    matched.end
		groups: matched.groups.clone()
	}
}

fn regexp_match_all_array(matches []RegExpMatchSnapshot, input string, pattern string, has_indices bool) Value {
	mut items := []Value{cap: matches.len}
	for matched in matches {
		items << regexp_match_array(matched, input, has_indices, pattern)
	}
	return array_value(items)
}

fn regexp_match_indices(matched RegExpMatchSnapshot, input string, group_names []string) Value {
	mut indices := [
		array_value([number_value(matched.start), number_value(matched.end)]),
	]
	for group in matched.groups {
		indices << regexp_group_indices(matched, input, group)
	}
	return array_value_with_fields(indices, {
		'groups': regexp_named_group_indices(matched, input, group_names)
	})
}

fn regexp_named_groups(groups []string, names []string) Value {
	if names.all(it == '') {
		return undefined_value()
	}
	mut fields := map[string]Value{}
	for index, name in names {
		if name == '' {
			continue
		}
		fields[name] = if index < groups.len {
			string_value(groups[index])
		} else {
			undefined_value()
		}
	}
	return object_value(fields)
}

fn regexp_named_group_indices(matched RegExpMatchSnapshot, input string, names []string) Value {
	if names.all(it == '') {
		return undefined_value()
	}
	mut fields := map[string]Value{}
	for index, name in names {
		if name == '' {
			continue
		}
		fields[name] = if index < matched.groups.len {
			regexp_group_indices(matched, input, matched.groups[index])
		} else {
			undefined_value()
		}
	}
	return object_value(fields)
}

fn regexp_group_indices(matched RegExpMatchSnapshot, input string, group string) Value {
	if group == '' {
		return undefined_value()
	}
	relative := input[matched.start..matched.end].index(group) or { return undefined_value() }
	start := matched.start + relative
	return array_value([number_value(start), number_value(start + group.len)])
}

fn regexp_capture_group_names(pattern string) []string {
	mut names := []string{}
	mut in_class := false
	mut index := 0
	for index < pattern.len {
		ch := pattern[index]
		if ch == `\\` {
			index += 2
			continue
		}
		if ch == `[` {
			in_class = true
		} else if ch == `]` {
			in_class = false
		} else if ch == `(` && !in_class {
			name, next := regexp_capture_group_name(pattern, index)
			if next > index {
				names << name
				index = next
				continue
			}
		}
		index++
	}
	return names
}

fn regexp_capture_group_name(pattern string, start int) (string, int) {
	if start + 1 >= pattern.len || pattern[start + 1] != `?` {
		return '', start + 1
	}
	if start + 2 >= pattern.len || pattern[start + 2] != `<` {
		return '', start
	}
	if start + 3 < pattern.len && (pattern[start + 3] == `=` || pattern[start + 3] == `!`) {
		return '', start
	}
	mut end := start + 3
	for end < pattern.len && pattern[end] != `>` {
		end++
	}
	if end >= pattern.len {
		return '', start
	}
	return pattern[start + 3..end], end + 1
}

fn literal_match_all_array(text string, needle string) Value {
	mut items := []Value{}
	mut cursor := 0
	for cursor <= text.len {
		index := text[cursor..].index(needle) or { break }
		absolute := cursor + index
		items << literal_match_array(needle, absolute, text)
		cursor = absolute + needle.len
	}
	return array_value(items)
}

fn regexp_match_all_empty_string(text string) Value {
	mut items := []Value{cap: text.len + 1}
	for index in 0 .. text.len + 1 {
		items << literal_match_array('', index, text)
	}
	return array_value(items)
}

fn literal_match_array(text string, index int, input string) Value {
	return array_value_with_fields([string_value(text)], {
		'index':  number_value(index)
		'input':  string_value(input)
		'groups': undefined_value()
	})
}

fn (mut runtime Runtime) replace_regexp_matches(text string, matches []RegExpMatchSnapshot, replacement Value, group_names []string) !string {
	mut out := strings.new_builder(text.len)
	mut cursor := 0
	for matched in matches {
		out.write_string(text[cursor..matched.start])
		out.write_string(runtime.replace_match_fragment(text, matched.text, matched.groups,
			group_names, matched.start, replacement)!)
		cursor = matched.end
	}
	out.write_string(text[cursor..])
	return out.str()
}

fn (mut runtime Runtime) replace_match(text string, start int, end int, matched_text string, groups []string, group_names []string, replacement Value) !string {
	expanded := runtime.replace_match_fragment(text, matched_text, groups, group_names, start,
		replacement)!
	return text[..start] + expanded + text[end..]
}

fn (mut runtime Runtime) replace_all_string_matches(text string, needle string, replacement Value) !string {
	if needle == '' {
		return text
	}
	mut out := strings.new_builder(text.len)
	mut offset := 0
	for offset < text.len {
		index := text[offset..].index(needle) or {
			out.write_string(text[offset..])
			return out.str()
		}
		absolute := offset + index
		out.write_string(text[offset..absolute])
		out.write_string(runtime.replace_match_fragment(text, needle, [], [], absolute, replacement)!)
		offset = absolute + needle.len
	}
	return out.str()
}

fn (mut runtime Runtime) replace_match_fragment(input string, matched_text string, groups []string, group_names []string, start int, replacement Value) !string {
	if is_callable(replacement) {
		return runtime.call_replace_callback(replacement, matched_text, groups, group_names, start,
			input)!
	}
	replacement_text := runtime.to_js_string_value(replacement)!
	if runtime.throwing {
		return ''
	}
	return expand_replace_replacement(replacement_text, matched_text, groups, group_names)
}

fn (mut runtime Runtime) call_replace_callback(replacement Value, matched_text string, groups []string, group_names []string, start int, input string) !string {
	mut values := []Value{cap: groups.len + 4}
	values << string_value(matched_text)
	for group in groups {
		values << string_value(group)
	}
	values << number_value(start)
	values << string_value(input)
	named := regexp_named_groups(groups, group_names)
	if named.kind != .undefined {
		values << named
	}
	result := runtime.call_callable_value(replacement, values, undefined_value())!
	if runtime.throwing {
		return ''
	}
	text := runtime.to_js_string_value(result)!
	if runtime.throwing {
		return ''
	}
	return text
}

fn expand_replace_replacement(replacement string, matched_text string, groups []string, group_names []string) string {
	mut out := strings.new_builder(replacement.len + matched_text.len)
	mut index := 0
	for index < replacement.len {
		if replacement[index] != `$` || index + 1 >= replacement.len {
			out.write_string(replacement[index..index + 1])
			index++
			continue
		}
		next := replacement[index + 1]
		match next {
			`$` {
				out.write_string('$')
				index += 2
			}
			`&` {
				out.write_string(matched_text)
				index += 2
			}
			`<` {
				name, next_index := replacement_group_name(replacement, index)
				if next_index > index {
					out.write_string(replacement_named_group_value(name, groups, group_names))
					index = next_index
					continue
				}
				out.write_string(replacement[index..index + 1])
				index++
			}
			else {
				if next >= `1` && next <= `9` {
					group_index := int(next) - int(`1`)
					if group_index < groups.len {
						out.write_string(groups[group_index])
						index += 2
						continue
					}
				}
				out.write_string(replacement[index..index + 1])
				index++
			}
		}
	}
	return out.str()
}

fn replacement_group_name(replacement string, dollar_index int) (string, int) {
	mut end := dollar_index + 2
	for end < replacement.len && replacement[end] != `>` {
		end++
	}
	if end >= replacement.len {
		return '', dollar_index
	}
	return replacement[dollar_index + 2..end], end + 1
}

fn replacement_named_group_value(name string, groups []string, group_names []string) string {
	for index, group_name in group_names {
		if group_name == name && index < groups.len {
			return groups[index]
		}
	}
	return ''
}
