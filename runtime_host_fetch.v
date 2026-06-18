module vjs_core

const host_fetch_body_key = '__veloscript_host_fetch_body__'
const host_fetch_headers_key = '__veloscript_host_fetch_headers__'
const host_fetch_text_native = 'Response.prototype.text'
const host_fetch_json_native = 'Response.prototype.json'

pub struct HostFetchResponse {
pub:
	url     string
	status  int = 200
	body    string
	mime    string
	headers map[string]string
}

fn (mut runtime Runtime) call_host_fetch_values(values []Value) !Value {
	if !runtime.policy.allow_network {
		return runtime.settled_promise(error_object_value('TypeError',
			string_value('host fetch denied by policy')), true)
	}
	specifier := if values.len > 0 { values[0] } else { undefined_value() }
	url := runtime.to_js_string_value(specifier)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	if url !in runtime.requested_fetches {
		runtime.requested_fetches << url
	}
	response := runtime.fetches[url] or {
		return runtime.settled_promise(error_object_value('TypeError',
			string_value('host fetch response missing for ${url}')), true)
	}
	return runtime.settled_promise(host_fetch_response_value(response), false)
}

fn host_fetch_response_value(response HostFetchResponse) Value {
	status := if response.status == 0 { 200 } else { response.status }
	mut hidden := map[string]Value{}
	hidden[host_fetch_body_key] = string_value(response.body)
	hidden[host_fetch_headers_key] = host_fetch_headers_value(response.headers)
	if response.mime != '' {
		hidden['mime'] = string_value(response.mime)
	}
	return object_value_with_hidden({
		'ok':      bool_value(status >= 200 && status < 300)
		'status':  number_value(status)
		'url':     string_value(response.url)
		'headers': hidden[host_fetch_headers_key]
		'text':    host_fetch_method_value('text')
		'json':    host_fetch_method_value('json')
	}, hidden, 'Response')
}

fn host_fetch_headers_value(headers map[string]string) Value {
	mut fields := map[string]Value{}
	for key, value in headers {
		fields[key.to_lower()] = string_value(value)
	}
	return object_value_with_text(fields, 'Headers')
}

fn host_fetch_method_value(name string) Value {
	native := if name == 'json' { host_fetch_json_native } else { host_fetch_text_native }
	return function_with_metadata(native_function_value(native, 0), name, 0)
}

fn is_host_fetch_response_native(name string) bool {
	return name == host_fetch_text_native || name == host_fetch_json_native
}

fn (mut runtime Runtime) call_host_fetch_response_native(func Value, this_arg Value) !Value {
	if this_arg.kind != .object || this_arg.text != 'Response' {
		return runtime.throw_type_error('${func.text} receiver is not Response')
	}
	body := this_arg.hidden[host_fetch_body_key] or { string_value('') }
	if func.text == host_fetch_text_native {
		return runtime.settled_promise(body, false)
	}
	parsed := runtime.json_parse_values([body])!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	return runtime.settled_promise(parsed, false)
}
