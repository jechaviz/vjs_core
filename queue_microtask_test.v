module vjs_core

fn test_queue_microtask_runs() {
	r := eval(EvalRequest{
		source: "queueMicrotask(function(){ document.title = 'qmt'; });"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert r.ok, r.error
	mut title := ''
	for op in r.ops {
		if op.kind == .set_title {
			title = op.value
		}
	}
	assert title == 'qmt', 'title=${title} ops=${r.ops.str()}'
}
