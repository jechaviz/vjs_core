module veloscript_core

fn (p Parser) is_import_declaration_start() bool {
	return p.peek_next().kind in [.str, .lbrace, .star, .name]
}

fn (mut p Parser) parse_import_stmt() !Stmt {
	if p.match_kind(.str) {
		return empty_import_stmt()
	}
	if p.match_kind(.lbrace) {
		p.parse_import_specifier_list()!
		p.consume_import_from()!
		return empty_import_stmt()
	}
	if p.match_kind(.star) {
		p.consume_import_namespace()!
		p.consume_import_from()!
		return empty_import_stmt()
	}
	if p.check(.name) {
		p.advance()
		if p.match_kind(.comma) {
			p.parse_import_after_default()!
		}
		p.consume_import_from()!
		return empty_import_stmt()
	}
	return error('unsupported import statement at ${p.peek().pos}')
}

fn empty_import_stmt() Stmt {
	return Stmt{
		kind: .expr
	}
}

fn (mut p Parser) parse_import_after_default() ! {
	if p.match_kind(.lbrace) {
		p.parse_import_specifier_list()!
		return
	}
	if p.match_kind(.star) {
		p.consume_import_namespace()!
		return
	}
	return error('unsupported import clause at ${p.peek().pos}')
}

fn (mut p Parser) parse_import_specifier_list() ! {
	for !p.check(.rbrace) && !p.check(.eof) {
		p.consume(.name, 'import specifier')!
		if p.match_name('as') {
			p.consume(.name, 'import alias')!
		}
		if p.check(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	p.consume(.rbrace, '}')!
}

fn (mut p Parser) consume_import_namespace() ! {
	if !p.match_name('as') {
		return error('expected as in namespace import at ${p.peek().pos}')
	}
	p.consume(.name, 'namespace import name')!
}

fn (mut p Parser) consume_import_from() ! {
	if !p.match_name('from') {
		return error('expected from in import declaration at ${p.peek().pos}')
	}
	p.consume(.str, 'import source')!
}
