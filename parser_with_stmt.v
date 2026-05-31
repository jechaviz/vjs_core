module veloscript_core

fn (mut p Parser) parse_with_stmt() !Stmt {
	p.consume(.lparen, '(')!
	object := p.parse_expr()!
	p.consume(.rparen, ')')!
	return Stmt{
		kind:  .with_stmt
		value: object
		body:  p.parse_stmt_body()!
	}
}
