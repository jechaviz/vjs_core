module veloscript_core

pub enum ScriptBackend {
	strict_literal
	veloscript
	veloscript_full
}

pub enum EvalDecision {
	run
	deny
	full_backend
}

pub struct EvalRequest {
pub:
	source  string
	url     string = 'about:blank'
	origin  string
	module  bool
	dom     DomSnapshot
	modules map[string]string
}

pub struct EvalPlan {
pub:
	decision    EvalDecision
	backend     ScriptBackend
	reason      string
	diagnostics []string
}

pub fn plan(request EvalRequest, policy RuntimePolicy) EvalPlan {
	source := request.source.trim_space()
	if source == '' {
		return eval_plan(.deny, .veloscript, 'empty script', ['veloscript.plan=deny'])
	}
	if source.len > policy.max_source_bytes {
		return eval_plan(.deny, .veloscript, 'source budget exceeded', [
			'veloscript.plan=deny',
		])
	}
	lower := source.to_lower()
	if lower.contains('fetch(') || lower.contains('xmlhttprequest') || lower.contains('filesystem')
		|| lower.contains('fs.') {
		return eval_plan(.deny, .veloscript, 'host capability denied', [
			'veloscript.plan=deny',
		])
	}
	if contains_full_engine_syntax(lower) {
		return eval_plan(.full_backend, .veloscript_full, 'full VeloScript backend required', [
			'veloscript.plan=full',
		])
	}
	return eval_plan(.run, .veloscript, 'supported VeloScript subset', [
		'veloscript.plan=run',
	])
}

pub fn eval(request EvalRequest, policy RuntimePolicy) RunResult {
	return eval_with_plan(request, policy, plan(request, policy))
}

pub fn eval_with_plan(request EvalRequest, policy RuntimePolicy, eval_plan_result EvalPlan) RunResult {
	if eval_plan_result.decision == .deny {
		return error_result(eval_plan_result.reason, eval_plan_result.diagnostics)
	}
	if eval_plan_result.decision == .full_backend {
		return error_result('full backend required: ${eval_plan_result.reason}',
			eval_plan_result.diagnostics)
	}
	return run_module_source(request.source, request.url, request.modules, request.module,
		request.dom, policy)
}

fn contains_full_engine_syntax(lower string) bool {
	needles := [
		' eval(',
	]
	for needle in needles {
		if lower.contains(needle) {
			return true
		}
	}
	return false
}

fn contains_keyword(source string, keyword string) bool {
	mut offset := 0
	for offset < source.len {
		relative := source[offset..].index(keyword) or { return false }
		index := offset + relative
		before_ok := index == 0 || !is_name_part(source[index - 1])
		after := index + keyword.len
		after_ok := after >= source.len || !is_name_part(source[after])
		if before_ok && after_ok {
			return true
		}
		offset = after
	}
	return false
}

fn eval_plan(decision EvalDecision, backend ScriptBackend, reason string, diagnostics []string) EvalPlan {
	return EvalPlan{
		decision:    decision
		backend:     backend
		reason:      reason
		diagnostics: diagnostics.clone()
	}
}
