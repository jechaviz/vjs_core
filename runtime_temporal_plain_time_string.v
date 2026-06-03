module veloscript_core

import strings

fn (mut runtime Runtime) temporal_plain_time_to_string_options_guard(args []Value) ! {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .undefined || is_ecmascript_object_value(value) {
		return
	}
	runtime.throw_type_error('Temporal.PlainTime.prototype.toString options must be an object')
}

fn temporal_plain_time_iso_string(parts TemporalPlainTimeParts) string {
	mut out := strings.new_builder(32)
	out.write_string(pad_int(parts.hour, 2))
	out.write_u8(`:`)
	out.write_string(pad_int(parts.minute, 2))
	out.write_u8(`:`)
	out.write_string(pad_int(parts.second, 2))
	fraction := temporal_plain_time_fraction_nanoseconds(parts)
	if fraction != 0 {
		out.write_u8(`.`)
		out.write_string(temporal_plain_time_fraction_text(fraction))
	}
	return out.str()
}

fn temporal_plain_time_fraction_nanoseconds(parts TemporalPlainTimeParts) int {
	return parts.millisecond * 1000000 + parts.microsecond * 1000 + parts.nanosecond
}

fn temporal_plain_time_fraction_text(fraction_nanoseconds int) string {
	mut fraction := fraction_nanoseconds.str()
	for fraction.len < 9 {
		fraction = '0' + fraction
	}
	for fraction.len > 0 && fraction.ends_with('0') {
		fraction = fraction[..fraction.len - 1]
	}
	return fraction
}
