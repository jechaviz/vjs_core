module vjs_core

pub struct RunResult {
pub:
	ok          bool
	value       Value
	error       string
	ops         []DomOp
	diagnostics []string
	// URLs the script passed to fetch() during the run (resolved or missing).
	// Lets the host pre-load them and re-run to satisfy runtime-computed fetches.
	requested_fetches []string
}

pub fn ok_result(value Value, ops []DomOp, diagnostics []string) RunResult {
	return RunResult{
		ok:          true
		value:       value
		ops:         ops.clone()
		diagnostics: diagnostics.clone()
	}
}

pub fn error_result(message string, diagnostics []string) RunResult {
	return RunResult{
		error:       message
		diagnostics: diagnostics.clone()
	}
}

pub fn (result RunResult) report() string {
	mut lines := [
		'veloscript.ok=${result.ok}',
		'veloscript.value=${result.value.display()}',
		'veloscript.error=${result.error}',
		'veloscript.ops=${result.ops.len}',
	]
	lines << result.diagnostics
	return lines.join('\n')
}
