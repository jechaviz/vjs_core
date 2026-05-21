module veloscript_core

import regex.pcre

fn (mut runtime Runtime) string_match(base Value, args []Expr) !Value {
	pattern := if args.len > 0 { runtime.eval_expr(args[0])! } else { regexp_value('', '') }
	if pattern.kind == .regexp {
		re := compile_regexp(pattern)!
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

fn replace_range(text string, start int, end int, replacement string) string {
	return text[..start] + replacement + text[end..]
}
