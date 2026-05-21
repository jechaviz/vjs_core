module veloscript_core

fn is_private_name(name string) bool {
	return name.starts_with('#')
}

fn add_instance_field_initializers(body []Stmt, fields []ClassField, derived bool) []Stmt {
	initializers := instance_field_statements(fields)
	if initializers.len == 0 {
		return body
	}
	if derived && body.len > 0 && is_super_call_stmt(body[0]) {
		mut merged := [body[0]]
		merged << initializers
		merged << body[1..]
		return merged
	}
	mut merged := initializers.clone()
	merged << body
	return merged
}

fn instance_field_statements(fields []ClassField) []Stmt {
	mut stmts := []Stmt{}
	for field in fields {
		if field.is_static {
			continue
		}
		stmts << Stmt{
			kind:   .assign
			target: Expr{
				kind:  .member
				value: field.name
				args:  [identifier('this')]
			}
			value:  field.value
		}
	}
	return stmts
}

fn is_super_call_stmt(stmt Stmt) bool {
	return stmt.kind == .expr && stmt.value.kind == .call && stmt.value.args.len > 0
		&& stmt.value.args[0].kind == .identifier && stmt.value.args[0].value == 'super'
}

fn (mut runtime Runtime) class_static_fields(fields []ClassField) !map[string]Value {
	mut values := map[string]Value{}
	for field in fields {
		if !field.is_static {
			continue
		}
		values[field.name] = if field.value.kind == .empty {
			undefined_value()
		} else {
			runtime.eval_expr(field.value)!
		}
	}
	return values
}
