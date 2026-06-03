module veloscript_core

fn (p Parser) is_import_declaration_start() bool {
	return import_declaration_next_kind(p.peek_next().kind)
}

fn import_declaration_next_kind(kind TokenKind) bool {
	match kind {
		.str, .lbrace, .star, .name {
			return true
		}
		else {
			return false
		}
	}
}

fn (mut p Parser) parse_import_stmt() !Stmt {
	if p.match_name('source') {
		local := p.consume(.name, 'source import binding')!.lit
		source := p.consume_import_from()!
		return Stmt{
			kind:    .expr
			mode:    'import_source'
			name:    source
			imports: [
				ModuleImportSpec{
					imported: 'source'
					local:    local
				},
			]
		}
	}
	if p.match_name('defer') {
		if !p.match_kind(.star) {
			return error('deferred import supports only namespace import at ${p.peek().pos}')
		}
		local := p.consume_import_namespace()!
		source := p.consume_import_from()!
		return Stmt{
			kind:    .expr
			mode:    'import_defer_namespace'
			name:    source
			imports: [
				ModuleImportSpec{
					imported: '*'
					local:    local
				},
			]
		}
	}
	if p.match_kind(.str) {
		source := p.previous().lit
		p.consume_import_attributes()!
		return Stmt{
			kind: .expr
			mode: 'import_side_effect'
			name: source
		}
	}
	if p.match_kind(.lbrace) {
		specs := p.parse_import_specifier_list()!
		source := p.consume_import_from()!
		return import_stmt(source, specs)
	}
	if p.match_kind(.star) {
		local := p.consume_import_namespace()!
		source := p.consume_import_from()!
		return Stmt{
			kind:    .expr
			mode:    'import_namespace'
			name:    source
			imports: [ModuleImportSpec{
				imported: '*'
				local:    local
			}]
		}
	}
	if p.check(.name) {
		default_local := p.advance().lit
		mut specs := [
			ModuleImportSpec{
				imported: 'default'
				local:    default_local
			},
		]
		if p.match_kind(.comma) {
			specs << p.parse_import_after_default()!
		}
		source := p.consume_import_from()!
		return import_stmt(source, specs)
	}
	return error('unsupported import statement at ${p.peek().pos}')
}

fn import_stmt(source string, specs []ModuleImportSpec) Stmt {
	return Stmt{
		kind:    .expr
		mode:    'import_named'
		name:    source
		imports: specs.clone()
	}
}

fn (mut p Parser) parse_import_after_default() ![]ModuleImportSpec {
	if p.match_kind(.lbrace) {
		return p.parse_import_specifier_list()
	}
	if p.match_kind(.star) {
		local := p.consume_import_namespace()!
		return [ModuleImportSpec{
			imported: '*'
			local:    local
		}]
	}
	return error('unsupported import clause at ${p.peek().pos}')
}

fn (mut p Parser) parse_import_specifier_list() ![]ModuleImportSpec {
	mut specs := []ModuleImportSpec{}
	for !p.check(.rbrace) && !p.check(.eof) {
		imported_is_string := p.check(.str)
		imported := p.parse_module_export_name('import specifier')!
		mut local := imported
		if p.match_name('as') {
			local = p.consume(.name, 'import alias')!.lit
		} else if imported_is_string {
			return error('expected as for string-named import at ${p.peek().pos}')
		}
		specs << ModuleImportSpec{
			imported: imported
			local:    local
		}
		if p.check(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	p.consume(.rbrace, '}')!
	return specs
}

fn (mut p Parser) consume_import_namespace() !string {
	if !p.match_name('as') {
		return error('expected as in namespace import at ${p.peek().pos}')
	}
	return p.consume(.name, 'namespace import name')!.lit
}

fn (mut p Parser) consume_import_from() !string {
	if !p.match_name('from') {
		return error('expected from in import declaration at ${p.peek().pos}')
	}
	source := p.consume(.str, 'import source')!.lit
	p.consume_import_attributes()!
	return source
}

fn (mut p Parser) consume_import_attributes() ! {
	if !p.match_name('with') && !p.match_name('assert') {
		return
	}
	p.consume(.lbrace, '{')!
	for !p.check(.rbrace) && !p.check(.eof) {
		if p.check(.name) || p.check(.str) {
			p.advance()
		} else {
			return error('expected import attribute key at ${p.peek().pos}')
		}
		p.consume(.colon, ':')!
		p.consume(.str, 'import attribute value')!
		if p.check(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	p.consume(.rbrace, '}')!
}
