module veloscript_core

fn (mut p Parser) parse_export_stmt() !Stmt {
	if p.match_name('default') {
		if p.check_name('async') && p.check_next_name('function') {
			p.advance()
			p.advance()
			return export_stmt_as(p.parse_export_async_function_stmt_with_default_name('__veloscript_default_export__')!,
				'default')
		}
		if p.match_name('function') {
			return export_stmt_as(p.parse_export_function_stmt_with_default_name('__veloscript_default_export__')!,
				'default')
		}
		if p.match_name('class') {
			return export_stmt_as(p.parse_class_stmt_with_default_name('__veloscript_default_export__')!,
				'default')
		}
		return Stmt{
			kind:      .var_decl
			mode:      'const'
			name:      '__veloscript_default_export__'
			value:     p.parse_expr()!
			export_as: 'default'
		}
	}
	if p.check_name('const') || p.check_name('let') || p.check_name('var') {
		mode := p.advance().lit
		return export_decl_stmt(p.parse_var_decl_after_keyword(mode)!)
	}
	if p.match_name('function') {
		return export_decl_stmt(p.parse_export_function_stmt()!)
	}
	if p.match_name('class') {
		return export_decl_stmt(p.parse_class_stmt()!)
	}
	if p.check_name('async') && p.check_next_name('function') {
		p.advance()
		p.advance()
		return export_decl_stmt(p.parse_export_async_function_stmt()!)
	}
	if p.match_kind(.star) {
		if p.match_name('as') {
			exported := p.parse_module_export_name('export namespace name')!
			source := p.consume_export_from()!
			return Stmt{
				kind:    .expr
				mode:    'export_specifiers'
				exports: [
					ModuleExportSpec{
						local:    '*'
						exported: exported
						source:   source
					},
				]
			}
		}
		source := p.consume_export_from()!
		return Stmt{
			kind: .expr
			mode: 'export_star'
			name: source
		}
	}
	if p.match_kind(.lbrace) {
		mut specs := p.parse_export_specifier_list()!
		if p.match_name('from') {
			source := p.consume(.str, 'export source')!.lit
			p.consume_import_attributes()!
			specs = export_specs_with_source(specs, source)
		}
		return Stmt{
			kind:    .expr
			mode:    'export_specifiers'
			exports: specs
		}
	}
	return error('unsupported export statement at ${p.peek().pos}')
}

fn (mut p Parser) parse_export_function_stmt() !Stmt {
	mode := if p.match_kind(.star) { 'generator' } else { '' }
	name := p.consume(.name, 'exported function name')!.lit
	return p.parse_export_function_stmt_with_name(mode, name)
}

fn (mut p Parser) parse_export_function_stmt_with_default_name(default_name string) !Stmt {
	mode := if p.match_kind(.star) { 'generator' } else { '' }
	name := if p.check(.name) { p.advance().lit } else { default_name }
	return p.parse_export_function_stmt_with_name(mode, name)
}

fn (mut p Parser) parse_export_function_stmt_with_name(mode string, name string) !Stmt {
	params := p.parse_params()!
	return Stmt{
		kind:     .func_decl
		mode:     mode
		name:     name
		params:   params.names
		defaults: params.defaults
		rest:     params.rest
		body:     with_param_prologue(p.parse_block()!, params)
	}
}

fn (mut p Parser) parse_export_async_function_stmt() !Stmt {
	mode := if p.match_kind(.star) { 'async_generator' } else { 'async' }
	name := p.consume(.name, 'exported async function name')!.lit
	return p.parse_export_function_stmt_with_name(mode, name)
}

fn (mut p Parser) parse_export_async_function_stmt_with_default_name(default_name string) !Stmt {
	mode := if p.match_kind(.star) { 'async_generator' } else { 'async' }
	name := if p.check(.name) { p.advance().lit } else { default_name }
	return p.parse_export_function_stmt_with_name(mode, name)
}

fn (mut p Parser) parse_export_specifier_list() ![]ModuleExportSpec {
	mut specs := []ModuleExportSpec{}
	for !p.check(.rbrace) && !p.check(.eof) {
		local := p.parse_module_export_name('export specifier')!
		mut exported := local
		if p.match_name('as') {
			exported = p.parse_module_export_name('export alias')!
		}
		specs << ModuleExportSpec{
			local:    local
			exported: exported
		}
		if p.check(.rbrace) {
			break
		}
		p.consume(.comma, ',')!
	}
	p.consume(.rbrace, '}')!
	return specs
}

fn export_decl_stmt(stmt Stmt) Stmt {
	return export_stmt_as(stmt, stmt.name)
}

fn export_stmt_as(stmt Stmt, export_as string) Stmt {
	return Stmt{
		kind:      stmt.kind
		name:      stmt.name
		mode:      stmt.mode
		declare:   stmt.declare
		target:    stmt.target
		value:     stmt.value
		body:      stmt.body
		else_body: stmt.else_body
		init:      stmt.init
		post:      stmt.post
		params:    stmt.params
		defaults:  stmt.defaults
		rest:      stmt.rest
		cases:     stmt.cases
		methods:   stmt.methods
		fields:    stmt.fields
		imports:   stmt.imports
		exports:   stmt.exports
		export_as: export_as
	}
}

fn (mut p Parser) consume_export_from() !string {
	if !p.match_name('from') {
		return error('expected from in export declaration at ${p.peek().pos}')
	}
	source := p.consume(.str, 'export source')!.lit
	p.consume_import_attributes()!
	return source
}

fn export_specs_with_source(specs []ModuleExportSpec, source string) []ModuleExportSpec {
	mut updated := []ModuleExportSpec{cap: specs.len}
	for spec in specs {
		updated << ModuleExportSpec{
			local:    spec.local
			exported: spec.exported
			source:   source
		}
	}
	return updated
}
