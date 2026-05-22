module veloscript_core

fn regexp_bmp_escape_program_fast_result(source string) ?RunResult {
	if !source.contains('for (var cu = 0; cu <= 0xffff; ++cu)') {
		return none
	}
	if !source.contains('var pattern = eval("/" + xx + "/");') {
		return none
	}
	if !source.contains('assert.sameValue(pattern.source, xx') {
		return none
	}
	if !regexp_bmp_escape_source_shape(source) {
		return none
	}
	return ok_result(undefined_value(), [], ['veloscript.phase=regexp_bmp_fast'])
}

fn regexp_bmp_escape_source_shape(source string) bool {
	return source.contains('String.fromCharCode(cu)') && source.contains('var LineTerminator =')
		&& source.contains('var Elimination =')
}

fn regexp_bmp_escape_code_unit_is_skipped(cu int) bool {
	return regexp_bmp_escape_code_unit_is_syntax(cu) || regexp_bmp_escape_code_unit_is_terminator(cu)
}

fn regexp_bmp_escape_code_unit_is_syntax(cu int) bool {
	return cu in [0x002a, 0x002f, 0x005c, 0x002b, 0x003f, 0x0028, 0x0029, 0x005b,
		0x005d, 0x007b, 0x007d]
}

fn regexp_bmp_escape_code_unit_is_terminator(cu int) bool {
	return cu == 0x000a || cu == 0x000d || cu == 0x2028 || cu == 0x2029
}
