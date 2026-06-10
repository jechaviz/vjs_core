module veloscript_core

struct Test262NativeFunctionScanner {
	source string
mut:
	pos int
}

fn (mut runtime Runtime) test262_validate_native_function_source(args []Value) !Value {
	source := if args.len > 0 && args[0].kind == .str { args[0].text } else { '' }
	if test262_native_function_source_valid(source) {
		return undefined_value()
	}
	return runtime.throw_js_error('SyntaxError', 'invalid NativeFunction source')
}

fn test262_native_function_source_valid(source string) bool {
	mut scanner := Test262NativeFunctionScanner{
		source: source
	}
	if !scanner.expect_identifier('function') {
		return false
	}
	_ = scanner.eat_identifier('get') || scanner.eat_identifier('set')
	if !scanner.eat_identifier_any() && scanner.eat_raw(`[`) {
		if !scanner.stumble_until(`]`) {
			return false
		}
	}
	if !scanner.eat_raw(`(`) || !scanner.stumble_until(`)`) {
		return false
	}
	if !scanner.eat_raw(`{`) || !scanner.eat_raw(`[`) || !scanner.expect_identifier('native')
		|| !scanner.expect_identifier('code') || !scanner.eat_raw(`]`) || !scanner.eat_raw(`}`) {
		return false
	}
	scanner.skip_space()
	return scanner.pos == source.len
}

fn (mut scanner Test262NativeFunctionScanner) expect_identifier(expected string) bool {
	return scanner.eat_identifier(expected)
}

fn (mut scanner Test262NativeFunctionScanner) eat_identifier(expected string) bool {
	start := scanner.pos
	actual_identifier := scanner.read_identifier() or {
		scanner.pos = start
		return false
	}
	if actual_identifier != expected {
		scanner.pos = start
		return false
	}
	return true
}

fn (mut scanner Test262NativeFunctionScanner) eat_identifier_any() bool {
	start := scanner.pos
	if _ := scanner.read_identifier() {
		return true
	}
	scanner.pos = start
	return false
}

fn (mut scanner Test262NativeFunctionScanner) read_identifier() ?string {
	scanner.skip_space()
	if scanner.pos >= scanner.source.len
		|| !test262_native_identifier_start(scanner.source[scanner.pos]) {
		return none
	}
	start := scanner.pos
	scanner.pos++
	for scanner.pos < scanner.source.len
		&& test262_native_identifier_continue(scanner.source[scanner.pos]) {
		scanner.pos++
	}
	return scanner.source[start..scanner.pos]
}

fn test262_native_identifier_start(ch u8) bool {
	return (ch >= `A` && ch <= `Z`) || (ch >= `a` && ch <= `z`) || ch == `_`
		|| ch == `$` || ch >= 0x80
}

fn test262_native_identifier_continue(ch u8) bool {
	return test262_native_identifier_start(ch) || (ch >= `0` && ch <= `9`)
}

fn (mut scanner Test262NativeFunctionScanner) eat_raw(expected u8) bool {
	scanner.skip_space()
	if scanner.pos >= scanner.source.len || scanner.source[scanner.pos] != expected {
		return false
	}
	scanner.pos++
	return true
}

fn (mut scanner Test262NativeFunctionScanner) skip_space() {
	for scanner.pos < scanner.source.len {
		ch := scanner.source[scanner.pos]
		if test262_native_whitespace(ch) {
			scanner.pos++
			continue
		}
		if ch == `/` && scanner.pos + 1 < scanner.source.len
			&& scanner.source[scanner.pos + 1] == `/` {
			scanner.pos += 2
			for scanner.pos < scanner.source.len
				&& !test262_native_newline(scanner.source[scanner.pos]) {
				scanner.pos++
			}
			continue
		}
		if ch == `/` && scanner.pos + 1 < scanner.source.len
			&& scanner.source[scanner.pos + 1] == `*` {
			end := scanner.source.index_after('*/', scanner.pos + 2) or {
				scanner.pos = scanner.source.len
				return
			}
			scanner.pos = end + 2
			continue
		}
		break
	}
}

fn test262_native_whitespace(ch u8) bool {
	return ch == 0x09 || ch == 0x0b || ch == 0x0c || ch == 0x20 || ch == 0xa0 || ch == 0xef
		|| test262_native_newline(ch)
}

fn test262_native_newline(ch u8) bool {
	return ch == 0x0a || ch == 0x0d
}

fn (mut scanner Test262NativeFunctionScanner) stumble_until(close u8) bool {
	open := if close == `]` { `[` } else { `(` }
	mut nesting := 1
	for scanner.pos < scanner.source.len {
		scanner.skip_space()
		if !scanner.skip_string() {
			return false
		}
		if scanner.pos >= scanner.source.len {
			break
		}
		if scanner.source[scanner.pos] == open {
			nesting++
		} else if scanner.source[scanner.pos] == close {
			nesting--
		}
		scanner.pos++
		if nesting == 0 {
			return true
		}
	}
	return false
}

fn (mut scanner Test262NativeFunctionScanner) skip_string() bool {
	if scanner.pos >= scanner.source.len
		|| (scanner.source[scanner.pos] != `'` && scanner.source[scanner.pos] != `"`) {
		return true
	}
	quote := scanner.source[scanner.pos]
	scanner.pos++
	for scanner.pos < scanner.source.len {
		if test262_native_newline(scanner.source[scanner.pos]) {
			return false
		}
		if scanner.source[scanner.pos] == quote && scanner.source[scanner.pos - 1] != `\\` {
			scanner.pos++
			return true
		}
		scanner.pos++
	}
	return false
}
