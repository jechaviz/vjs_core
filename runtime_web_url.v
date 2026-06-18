module vjs_core

// URL / URLSearchParams: real (best-effort) parsing. Ubiquitous in page scripts
// (`new URL(href)`, `new URLSearchParams(location.search)`); previously aborted
// with "new target is not a constructor". URL exposes the standard string
// components; URLSearchParams stores the query in a hidden field and parses it
// per call for get/getAll/has/toString/forEach.

fn is_url_constructor(name string) bool {
	return name == 'URL' || name == 'URLSearchParams'
}

fn (mut runtime Runtime) new_url_like(name string, args []Value) !Value {
	if name == 'URLSearchParams' {
		init := if args.len > 0 { runtime.to_js_string_value(args[0]) or { '' } } else { '' }
		return url_search_params_value(init.trim_string_left('?'))
	}
	href := if args.len > 0 { runtime.to_js_string_value(args[0]) or { '' } } else { '' }
	base := if args.len > 1 && args[1].kind !in [.undefined, .null] {
		runtime.to_js_string_value(args[1]) or { '' }
	} else {
		''
	}
	return url_value(parse_url(href, base))
}

struct ParsedUrl {
	href     string
	protocol string
	hostname string
	port     string
	host     string
	pathname string
	search   string
	hash     string
	origin   string
}

fn url_has_scheme(s string) bool {
	idx := s.index(':') or { return false }
	return url_is_scheme(s[..idx])
}

fn url_is_scheme(s string) bool {
	if s == '' {
		return false
	}
	for i, c in s {
		if i == 0 && !((c >= `a` && c <= `z`) || (c >= `A` && c <= `Z`)) {
			return false
		}
		if !((c >= `a` && c <= `z`) || (c >= `A` && c <= `Z`) || (c >= `0` && c <= `9`)
			|| c in [`+`, `-`, `.`]) {
			return false
		}
	}
	return true
}

fn parse_url(href string, base string) ParsedUrl {
	mut s := href.trim_space()
	if !url_has_scheme(s) && base != '' {
		bp := parse_url(base, '')
		if s.starts_with('//') {
			s = bp.protocol + s
		} else if s.starts_with('/') {
			s = bp.origin + s
		} else if s.starts_with('?') {
			s = bp.origin + bp.pathname + s
		} else if s.starts_with('#') {
			s = bp.origin + bp.pathname + bp.search + s
		} else {
			dir := bp.pathname.all_before_last('/')
			s = bp.origin + dir + '/' + s
		}
	}
	full := s
	mut rest := s
	mut protocol := ''
	if idx := rest.index(':') {
		if url_is_scheme(rest[..idx]) {
			protocol = rest[..idx] + ':'
			rest = rest[idx + 1..]
		}
	}
	mut hash := ''
	if hidx := rest.index('#') {
		hash = rest[hidx..]
		rest = rest[..hidx]
	}
	mut search := ''
	if sidx := rest.index('?') {
		search = rest[sidx..]
		rest = rest[..sidx]
	}
	mut authority := ''
	mut pathname := ''
	if rest.starts_with('//') {
		after := rest[2..]
		if pidx := after.index('/') {
			authority = after[..pidx]
			pathname = after[pidx..]
		} else {
			authority = after
		}
	} else {
		pathname = rest
	}
	mut host := authority
	if at := host.last_index('@') {
		host = host[at + 1..]
	}
	mut hostname := host
	mut port := ''
	if cidx := host.last_index(':') {
		hostname = host[..cidx]
		port = host[cidx + 1..]
	}
	if pathname == '' && authority != '' {
		pathname = '/'
	}
	origin := if protocol != '' && host != '' { protocol + '//' + host } else { 'null' }
	return ParsedUrl{
		href:     full
		protocol: protocol
		hostname: hostname
		port:     port
		host:     host
		pathname: pathname
		search:   search
		hash:     hash
		origin:   origin
	}
}

fn url_value(p ParsedUrl) Value {
	mut f := map[string]Value{}
	f['href'] = string_value(p.href)
	f['protocol'] = string_value(p.protocol)
	f['hostname'] = string_value(p.hostname)
	f['port'] = string_value(p.port)
	f['host'] = string_value(p.host)
	f['pathname'] = string_value(p.pathname)
	f['search'] = string_value(p.search)
	f['hash'] = string_value(p.hash)
	f['origin'] = string_value(p.origin)
	f['searchParams'] = url_search_params_value(p.search.trim_string_left('?'))
	f['toString'] = native_function_value('URL.toString', 0)
	f['toJSON'] = native_function_value('URL.toString', 0)
	return object_value_with_text(f, 'URL')
}

fn url_search_params_value(query string) Value {
	mut f := map[string]Value{}
	f['get'] = native_function_value('URLSearchParams.get', 1)
	f['getAll'] = native_function_value('URLSearchParams.getAll', 1)
	f['has'] = native_function_value('URLSearchParams.has', 1)
	f['toString'] = native_function_value('URLSearchParams.toString', 0)
	f['forEach'] = native_function_value('URLSearchParams.forEach', 1)
	mut hidden := map[string]Value{}
	hidden['__usp_query__'] = string_value(query)
	return object_value_with_hidden(f, hidden, 'URLSearchParams')
}

fn url_decode_component(s string) string {
	return s.replace('+', ' ')
}

fn parse_query_pairs(q string) [][]string {
	mut pairs := [][]string{}
	for part in q.split('&') {
		if part == '' {
			continue
		}
		if eq := part.index('=') {
			pairs << [url_decode_component(part[..eq]), url_decode_component(part[eq + 1..])]
		} else {
			pairs << [url_decode_component(part), '']
		}
	}
	return pairs
}

fn is_url_native(name string) bool {
	return name == 'URL.toString' || name.starts_with('URLSearchParams.')
}

fn (mut runtime Runtime) call_url_native(name string, this_arg Value, args []Value) !Value {
	if name == 'URL.toString' {
		return this_arg.fields['href'] or { string_value('') }
	}
	query := (this_arg.hidden['__usp_query__'] or { string_value('') }).text
	pairs := parse_query_pairs(query)
	key := if args.len > 0 { runtime.to_js_string_value(args[0]) or { '' } } else { '' }
	match name {
		'URLSearchParams.get' {
			for p in pairs {
				if p[0] == key {
					return string_value(p[1])
				}
			}
			return null_value()
		}
		'URLSearchParams.getAll' {
			mut items := []Value{}
			for p in pairs {
				if p[0] == key {
					items << string_value(p[1])
				}
			}
			return array_value(items)
		}
		'URLSearchParams.has' {
			for p in pairs {
				if p[0] == key {
					return bool_value(true)
				}
			}
			return bool_value(false)
		}
		'URLSearchParams.toString' {
			return string_value(query)
		}
		'URLSearchParams.forEach' {
			cb := if args.len > 0 { args[0] } else { undefined_value() }
			if is_callable(cb) {
				for p in pairs {
					runtime.call_callable_value(cb, [string_value(p[1]), string_value(p[0])],
						undefined_value())!
				}
			}
			return undefined_value()
		}
		else {
			return undefined_value()
		}
	}
}
