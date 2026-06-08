module veloscript_core

fn validate_dynamic_function_private_identifiers(stmt Stmt) ! {
	if stmt.source == '' {
		return
	}
	if dynamic_function_source_has_free_private_identifier(stmt.source) {
		return error('invalid private identifier')
	}
}

fn dynamic_function_source_has_free_private_identifier(source string) bool {
	tokens := lex(source) or { return false }
	mut brace_depth := 0
	mut pending_class := false
	mut class_body_depths := []int{}
	for tok in tokens {
		if tok.kind == .eof {
			break
		}
		if tok.kind == .name && tok.lit == 'class' {
			pending_class = true
			continue
		}
		if tok.kind == .lbrace {
			brace_depth++
			if pending_class {
				class_body_depths << brace_depth
				pending_class = false
			}
			continue
		}
		if tok.kind == .rbrace {
			if class_body_depths.len > 0
				&& class_body_depths[class_body_depths.len - 1] == brace_depth {
				class_body_depths = dynamic_private_depths_without_last(class_body_depths)
			}
			if brace_depth > 0 {
				brace_depth--
			}
			continue
		}
		if tok.kind == .hash && class_body_depths.len == 0 {
			return true
		}
	}
	return false
}

fn dynamic_private_depths_without_last(depths []int) []int {
	mut out := []int{cap: depths.len}
	for index, depth in depths {
		if index + 1 < depths.len {
			out << depth
		}
	}
	return out
}
