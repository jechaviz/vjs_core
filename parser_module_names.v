module veloscript_core

fn (mut p Parser) parse_module_export_name(label string) !string {
	if p.check(.name) || p.check(.str) {
		return p.advance().lit
	}
	return error('expected ${label} at ${p.peek().pos}')
}
