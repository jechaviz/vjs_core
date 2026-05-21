module veloscript_core

import regex.pcre
import strings

fn (mut runtime Runtime) string_match(base Value, args []Expr) !Value {
	pattern := if args.len > 0 { runtime.eval_expr(args[0])! } else { regexp_value('', '') }
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
		if pattern.flags.contains('g') {
			return regexp_global_match_array(re.find_all(base.text))
		}
		matched := re.find(base.text) or { return null_value() }
		return regexp_match_array(matched)
	}
	needle := pattern.display()
	if string_index_of(base.text, needle, 0) < 0 {
		return null_value()
	}
	return array_value([string_value(needle)])
}

fn (mut runtime Runtime) string_search(base Value, args []Expr) !Value {
	pattern := if args.len > 0 { runtime.eval_expr(args[0])! } else { regexp_value('', '') }
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
		matched := re.find(base.text) or { return number_value(-1) }
		return number_value(matched.start)
	}
	return number_value(string_index_of(base.text, pattern.display(), 0))
}

fn (mut runtime Runtime) string_replace(base Value, args []Expr) !Value {
	pattern := if args.len > 0 { runtime.eval_expr(args[0])! } else { string_value('undefined') }
	replacement := if args.len > 1 { runtime.eval_expr(args[1])!.display() } else { 'undefined' }
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
		if pattern.flags.contains('g') {
			matches := re.find_all(base.text)
			if matches.len == 0 {
				return string_value(base.text)
			}
			return string_value(replace_regexp_matches(base.text, matches, replacement))
		}
		matched := re.find(base.text) or { return string_value(base.text) }
		return string_value(replace_range(base.text, matched.start, matched.end, replacement))
	}
	needle := pattern.display()
	index := string_index_of(base.text, needle, 0)
	if index < 0 {
		return string_value(base.text)
	}
	start := int(index)
	return string_value(replace_range(base.text, start, start + needle.len, replacement))
}

fn regexp_match_array(matched pcre.Match) Value {
	mut items := [string_value(matched.text)]
	for group in matched.groups {
		items << string_value(group)
	}
	return array_value(items)
}

fn regexp_global_match_array(matches []pcre.Match) Value {
	if matches.len == 0 {
		return null_value()
	}
	mut items := []Value{cap: matches.len}
	for matched in matches {
		items << string_value(matched.text)
	}
	return array_value(items)
}

fn replace_regexp_matches(text string, matches []pcre.Match, replacement string) string {
	mut out := strings.new_builder(text.len + replacement.len * matches.len)
	mut cursor := 0
	for matched in matches {
		out.write_string(text[cursor..matched.start])
		out.write_string(replacement)
		cursor = matched.end
	}
	out.write_string(text[cursor..])
	return out.str()
}

fn replace_range(text string, start int, end int, replacement string) string {
	return text[..start] + replacement + text[end..]
}
