module vjs_core

import vnum

const base64_alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
const base64_url_alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
const uint8_decode_unbounded = int(0x3fffffff)

struct Uint8Base64Options {
	alphabet            string
	last_chunk_handling string
	omit_padding        bool
}

struct Uint8DecodeResult {
	read          int
	bytes         []Value
	has_error     bool
	error_message string
}

fn uint8_array_from_hex_value(text string) !Value {
	result := uint8_values_from_hex_limited(text, uint8_decode_unbounded)
	if result.has_error {
		return error(result.error_message)
	}
	return typed_array_value_owned('Uint8Array', result.bytes)
}

fn uint8_array_from_base64_value(text string) !Value {
	result := uint8_values_from_base64_limited(text, uint8_base64_default_options(),
		uint8_decode_unbounded)
	if result.has_error {
		return error(result.error_message)
	}
	return typed_array_value_owned('Uint8Array', result.bytes)
}

fn uint8_values_from_hex(text string) ![]Value {
	result := uint8_values_from_hex_limited(text, uint8_decode_unbounded)
	if result.has_error {
		return error(result.error_message)
	}
	return result.bytes
}

fn uint8_values_from_base64(text string) ![]Value {
	result := uint8_values_from_base64_limited(text, uint8_base64_default_options(),
		uint8_decode_unbounded)
	if result.has_error {
		return error(result.error_message)
	}
	return result.bytes
}

fn (mut runtime Runtime) uint8_array_from_hex_static(values []Value) !Value {
	if values.len == 0 || values[0].kind != .str {
		return runtime.throw_type_error('Uint8Array.fromHex requires a string')
	}
	result := uint8_values_from_hex_limited(values[0].text, uint8_decode_unbounded)
	if result.has_error {
		return runtime.throw_syntax_error(result.error_message)
	}
	return typed_array_value_owned('Uint8Array', result.bytes)
}

fn (mut runtime Runtime) uint8_array_from_base64_static(values []Value) !Value {
	if values.len == 0 || values[0].kind != .str {
		return runtime.throw_type_error('Uint8Array.fromBase64 requires a string')
	}
	options_value := if values.len > 1 { values[1] } else { undefined_value() }
	options := runtime.uint8_base64_decode_options(options_value)!
	if runtime.throwing {
		return undefined_value()
	}
	result := uint8_values_from_base64_limited(values[0].text, options, uint8_decode_unbounded)
	if result.has_error {
		return runtime.throw_syntax_error(result.error_message)
	}
	return typed_array_value_owned('Uint8Array', result.bytes)
}

fn (mut runtime Runtime) uint8_base64_decode_options(value Value) !Uint8Base64Options {
	mut options := uint8_base64_default_options()
	if value.kind == .undefined {
		return options
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Uint8Array base64 options must be an object')
		return options
	}
	alphabet := runtime.object_get_property_value(value, 'alphabet')!
	if runtime.throwing {
		return options
	}
	if alphabet.kind != .undefined {
		if alphabet.kind != .str || alphabet.text !in ['base64', 'base64url'] {
			runtime.throw_type_error('Uint8Array base64 alphabet option is invalid')
			return options
		}
		options = Uint8Base64Options{
			...options
			alphabet: alphabet.text
		}
	}
	last := runtime.object_get_property_value(value, 'lastChunkHandling')!
	if runtime.throwing {
		return options
	}
	if last.kind != .undefined {
		if last.kind != .str || last.text !in ['loose', 'strict', 'stop-before-partial'] {
			runtime.throw_type_error('Uint8Array base64 lastChunkHandling option is invalid')
			return options
		}
		options = Uint8Base64Options{
			...options
			last_chunk_handling: last.text
		}
	}
	return options
}

fn (mut runtime Runtime) uint8_base64_encode_options(value Value) !Uint8Base64Options {
	mut options := uint8_base64_default_options()
	if value.kind == .undefined {
		return options
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Uint8Array.prototype.toBase64 options must be an object')
		return options
	}
	alphabet := runtime.object_get_property_value(value, 'alphabet')!
	if runtime.throwing {
		return options
	}
	if alphabet.kind != .undefined {
		if alphabet.kind != .str || alphabet.text !in ['base64', 'base64url'] {
			runtime.throw_type_error('Uint8Array base64 alphabet option is invalid')
			return options
		}
		options = Uint8Base64Options{
			...options
			alphabet: alphabet.text
		}
	}
	omit_padding := runtime.object_get_property_value(value, 'omitPadding')!
	if runtime.throwing {
		return options
	}
	options = Uint8Base64Options{
		...options
		omit_padding: omit_padding.truthy()
	}
	return options
}

fn uint8_base64_default_options() Uint8Base64Options {
	return Uint8Base64Options{
		alphabet:            'base64'
		last_chunk_handling: 'loose'
		omit_padding:        false
	}
}

fn uint8_array_to_hex_value(base Value) Value {
	mut out := []u8{cap: base.items.len * 2}
	for item in base.items {
		byte := int(to_number(item)) & 0xff
		out << hex_char(byte >> 4)
		out << hex_char(byte & 0xf)
	}
	return string_value(out.bytestr())
}

fn uint8_array_to_base64_value(base Value, options Uint8Base64Options) Value {
	alphabet := if options.alphabet == 'base64url' { base64_url_alphabet } else { base64_alphabet }
	padding := !options.omit_padding
	mut out := []u8{cap: ((base.items.len + 2) / 3) * 4}
	mut index := 0
	for index < base.items.len {
		first := int(to_number(base.items[index])) & 0xff
		second := if index + 1 < base.items.len {
			int(to_number(base.items[index + 1])) & 0xff
		} else {
			0
		}
		third := if index + 2 < base.items.len {
			int(to_number(base.items[index + 2])) & 0xff
		} else {
			0
		}
		out << alphabet[(first / 4) & 0x3f]
		out << alphabet[((first & 0x03) * 16) | ((second / 16) & 0x0f)]
		if index + 1 < base.items.len {
			out << alphabet[((second & 0x0f) * 4) | ((third / 64) & 0x03)]
		} else if padding {
			out << `=`
		}
		if index + 2 < base.items.len {
			out << alphabet[third & 0x3f]
		} else if padding {
			out << `=`
		}
		index += 3
	}
	return string_value(out.bytestr())
}

fn (mut runtime Runtime) uint8_array_set_from_hex(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('Uint8Array.prototype.setFromHex requires a string')
	}
	source_value := runtime.eval_expr(args[0])!
	if runtime.throwing {
		return undefined_value()
	}
	if source_value.kind != .str {
		return runtime.throw_type_error('Uint8Array.prototype.setFromHex requires a string')
	}
	result := uint8_values_from_hex_limited(source_value.text,
		runtime.typed_array_current_length(base))
	updated := runtime.uint8_array_write_decoded_bytes(base, result.bytes)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, updated)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	if result.has_error {
		return runtime.throw_syntax_error(result.error_message)
	}
	return uint8_decode_count_object(result.read, result.bytes.len)
}

fn (mut runtime Runtime) uint8_array_set_from_base64(target Expr, base Value, args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('Uint8Array.prototype.setFromBase64 requires a string')
	}
	source_value := runtime.eval_expr(args[0])!
	if runtime.throwing {
		return undefined_value()
	}
	if source_value.kind != .str {
		return runtime.throw_type_error('Uint8Array.prototype.setFromBase64 requires a string')
	}
	options_value := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	if runtime.throwing {
		return undefined_value()
	}
	options := runtime.uint8_base64_decode_options(options_value)!
	if runtime.throwing {
		return undefined_value()
	}
	result := uint8_values_from_base64_limited(source_value.text, options,
		runtime.typed_array_current_length(base))
	updated := runtime.uint8_array_write_decoded_bytes(base, result.bytes)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, updated)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	if result.has_error {
		return runtime.throw_syntax_error(result.error_message)
	}
	return uint8_decode_count_object(result.read, result.bytes.len)
}

fn (mut runtime Runtime) uint8_array_write_decoded_bytes(base Value, decoded []Value) !Value {
	if decoded.len == 0 {
		return base
	}
	mut items := []Value{}
	if _ := runtime.typed_array_backing_buffer(base) {
		items = runtime.typed_array_current_items(base)!
	} else {
		items = base.items.clone()
	}
	limit := vnum.min_int(decoded.len, items.len)
	mut hidden := base.hidden.clone()
	for index in 0 .. limit {
		items[index] = decoded[index]
		hidden[typed_array_materialized_key(index)] = bool_value(true)
	}
	marked := value_with_own_properties(base, base.fields, hidden)
	return runtime.typed_array_update_items_result(marked, items)
}

fn uint8_decode_count_object(read int, written int) Value {
	return object_value({
		'read':    number_value(read)
		'written': number_value(written)
	})
}

fn uint8_values_from_hex_limited(text string, max_length int) Uint8DecodeResult {
	if text.len % 2 != 0 {
		return uint8_decode_error(0, 'Uint8Array invalid hex length')
	}
	limit := normalized_decode_limit(max_length, text.len / 2)
	mut values := []Value{cap: limit}
	mut read := 0
	for read < text.len && values.len < limit {
		hi := hex_digit_value(text[read]) or {
			return Uint8DecodeResult{
				read:          read
				bytes:         values
				has_error:     true
				error_message: 'Uint8Array invalid hex digit'
			}
		}
		lo := hex_digit_value(text[read + 1]) or {
			return Uint8DecodeResult{
				read:          read
				bytes:         values
				has_error:     true
				error_message: 'Uint8Array invalid hex digit'
			}
		}
		values << number_value(f64((hi * 16) + lo))
		read += 2
	}
	return Uint8DecodeResult{
		read:  read
		bytes: values
	}
}

fn uint8_values_from_base64_limited(text string, options Uint8Base64Options, max_length int) Uint8DecodeResult {
	limit := normalized_decode_limit(max_length, text.len)
	if limit == 0 {
		return Uint8DecodeResult{}
	}
	mut values := []Value{cap: limit}
	mut chunk := []u8{cap: 4}
	mut read := 0
	mut index := 0
	for {
		index = base64_skip_ascii_whitespace(text, index)
		if index == text.len {
			return uint8_base64_finish_chunk(text.len, read, values, chunk, options)
		}
		mut ch := text[index]
		index++
		if ch == `=` {
			return uint8_base64_finish_padding(text, index, read, values, chunk, options)
		}
		normalized := base64_normalized_digit(ch, options.alphabet) or {
			return Uint8DecodeResult{
				read:          read
				bytes:         values
				has_error:     true
				error_message: 'Uint8Array invalid base64 digit'
			}
		}
		ch = normalized
		remaining := limit - values.len
		if (remaining == 1 && chunk.len == 2) || (remaining == 2 && chunk.len == 3) {
			return Uint8DecodeResult{
				read:  read
				bytes: values
			}
		}
		chunk << ch
		if chunk.len == 4 {
			decoded := uint8_base64_decode_chunk(chunk, false) or {
				return Uint8DecodeResult{
					read:          read
					bytes:         values
					has_error:     true
					error_message: err.msg()
				}
			}
			values << decoded
			chunk = []u8{cap: 4}
			read = index
			if values.len == limit {
				return Uint8DecodeResult{
					read:  read
					bytes: values
				}
			}
		}
	}
	return Uint8DecodeResult{}
}

fn uint8_base64_finish_chunk(length int, read int, values []Value, chunk []u8, options Uint8Base64Options) Uint8DecodeResult {
	if chunk.len == 0 {
		return Uint8DecodeResult{
			read:  length
			bytes: values
		}
	}
	if options.last_chunk_handling == 'stop-before-partial' {
		return Uint8DecodeResult{
			read:  read
			bytes: values
		}
	}
	if options.last_chunk_handling == 'strict' || chunk.len == 1 {
		return uint8_decode_error_with_bytes(read, values, 'Uint8Array invalid base64 length')
	}
	decoded := uint8_base64_decode_chunk(chunk, false) or {
		return uint8_decode_error_with_bytes(read, values, err.msg())
	}
	mut out := values.clone()
	out << decoded
	return Uint8DecodeResult{
		read:  length
		bytes: out
	}
}

fn uint8_base64_finish_padding(text string, after_equal int, read int, values []Value, chunk []u8, options Uint8Base64Options) Uint8DecodeResult {
	if chunk.len < 2 {
		return uint8_decode_error_with_bytes(read, values, 'Uint8Array invalid base64 padding')
	}
	mut index := base64_skip_ascii_whitespace(text, after_equal)
	if chunk.len == 2 {
		if index == text.len {
			if options.last_chunk_handling == 'stop-before-partial' {
				return Uint8DecodeResult{
					read:  read
					bytes: values
				}
			}
			return uint8_decode_error_with_bytes(read, values, 'Uint8Array invalid base64 padding')
		}
		if text[index] == `=` {
			index = base64_skip_ascii_whitespace(text, index + 1)
		}
	}
	if index < text.len {
		return uint8_decode_error_with_bytes(read, values, 'Uint8Array invalid base64 padding')
	}
	decoded := uint8_base64_decode_chunk(chunk, options.last_chunk_handling == 'strict') or {
		return uint8_decode_error_with_bytes(read, values, err.msg())
	}
	mut out := values.clone()
	out << decoded
	return Uint8DecodeResult{
		read:  text.len
		bytes: out
	}
}

fn uint8_base64_decode_chunk(chunk []u8, throw_on_extra_bits bool) ![]Value {
	if chunk.len < 2 || chunk.len > 4 {
		return error('Uint8Array invalid base64 length')
	}
	a := base64_digit_value(chunk[0]) or { return error('Uint8Array invalid base64 digit') }
	b := base64_digit_value(chunk[1]) or { return error('Uint8Array invalid base64 digit') }
	c := if chunk.len > 2 { base64_digit_value(chunk[2]) or {
			return error('Uint8Array invalid base64 digit')} } else { 0 }
	d := if chunk.len > 3 { base64_digit_value(chunk[3]) or {
			return error('Uint8Array invalid base64 digit')} } else { 0 }
	first := (a * 4) | (b / 16)
	second := ((b & 0x0f) * 16) | (c / 4)
	third := ((c & 0x03) * 64) | d
	if chunk.len == 2 {
		if throw_on_extra_bits && second != 0 {
			return error('Uint8Array invalid base64 extra bits')
		}
		return [number_value(f64(first))]
	}
	if chunk.len == 3 {
		if throw_on_extra_bits && third != 0 {
			return error('Uint8Array invalid base64 extra bits')
		}
		return [number_value(f64(first)), number_value(f64(second))]
	}
	return [number_value(f64(first)), number_value(f64(second)),
		number_value(f64(third))]
}

fn normalized_decode_limit(max_length int, source_limit int) int {
	if max_length < 0 || max_length > source_limit {
		return source_limit
	}
	return max_length
}

fn uint8_decode_error(read int, message string) Uint8DecodeResult {
	return uint8_decode_error_with_bytes(read, [], message)
}

fn uint8_decode_error_with_bytes(read int, bytes []Value, message string) Uint8DecodeResult {
	return Uint8DecodeResult{
		read:          read
		bytes:         bytes
		has_error:     true
		error_message: message
	}
}

fn base64_skip_ascii_whitespace(text string, start int) int {
	mut index := start
	for index < text.len && base64_is_ascii_whitespace(text[index]) {
		index++
	}
	return index
}

fn base64_is_ascii_whitespace(ch u8) bool {
	return ch == `\t` || ch == `\n` || ch == u8(0x0c) || ch == `\r` || ch == ` `
}

fn base64_normalized_digit(ch u8, alphabet string) ?u8 {
	if alphabet == 'base64url' {
		if ch == `+` || ch == `/` {
			return none
		}
		if ch == `-` {
			return u8(`+`)
		}
		if ch == `_` {
			return u8(`/`)
		}
	}
	if _ := base64_digit_value(ch) {
		return ch
	}
	return none
}

fn base64_digit_value(ch u8) ?int {
	if ch >= `A` && ch <= `Z` {
		return int(ch - `A`)
	}
	if ch >= `a` && ch <= `z` {
		return int(ch - `a`) + 26
	}
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`) + 52
	}
	if ch == `+` {
		return 62
	}
	if ch == `/` {
		return 63
	}
	return none
}

fn hex_digit_value(ch u8) ?int {
	if ch >= `0` && ch <= `9` {
		return int(ch - `0`)
	}
	if ch >= `a` && ch <= `f` {
		return int(ch - `a`) + 10
	}
	if ch >= `A` && ch <= `F` {
		return int(ch - `A`) + 10
	}
	return none
}

fn hex_char(value int) u8 {
	return '0123456789abcdef'[value & 0xf]
}
