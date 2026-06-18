module vjs_core

fn title_op_value(res RunResult) string {
	for op in res.ops {
		if op.kind == .set_title {
			return op.value
		}
	}
	return ''
}

fn test_settimeout_callback_runs() {
	res := eval(EvalRequest{
		source: "setTimeout(function(){ document.title = 'done'; }, 0);"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert res.ok, res.error
	assert title_op_value(res) == 'done', res.ops.str()
}

fn test_setinterval_callback_runs() {
	res := eval(EvalRequest{
		source: "setInterval(function(){ document.title = 'tick'; }, 10);"
		url:    'https://e/'
	}, RuntimePolicy{ max_source_bytes: 4096 })
	assert res.ok, res.error
	assert title_op_value(res) == 'tick', res.ops.str()
}
