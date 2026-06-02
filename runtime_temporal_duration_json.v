module veloscript_core

import strings

fn (mut runtime Runtime) temporal_duration_to_json_value(parts TemporalDurationParts) !Value {
	return string_value(temporal_duration_to_json_text(parts))
}

fn temporal_duration_to_json_text(parts TemporalDurationParts) string {
	sign := temporal_duration_sign(parts)
	mut out := strings.new_builder(64)
	if sign < 0 {
		out.write_string('-P')
	} else {
		out.write_u8(`P`)
	}
	mut has_date := false
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.years),
		`Y`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.months),
		`M`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.weeks),
		`W`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.days),
		`D`)
	{
		has_date = true
	}
	time := temporal_duration_to_json_time_display(parts)
	time_text := temporal_duration_time_string(time, has_date, TemporalDurationStringOptions{
		precision:     temporal_duration_precision_auto
		increment:     1
		rounding_mode: 'trunc'
	})
	if time_text != '' {
		out.write_u8(`T`)
		out.write_string(time_text)
	}
	if !has_date && time_text == '' {
		return 'PT0S'
	}
	return out.str()
}

fn temporal_duration_to_json_time_display(parts TemporalDurationParts) TemporalDurationDisplayTime {
	seconds, fraction := temporal_decimal_div_mod_i64(temporal_duration_second_total_nanoseconds(parts),
		temporal_duration_ns_per_second)
	return TemporalDurationDisplayTime{
		days:                 '0'
		hours:                temporal_duration_abs_integer_text(parts.hours)
		minutes:              temporal_duration_abs_integer_text(parts.minutes)
		seconds:              seconds
		fraction_nanoseconds: fraction
	}
}

fn temporal_duration_second_total_nanoseconds(parts TemporalDurationParts) string {
	mut total := '0'
	total = temporal_decimal_add_scaled_integer(total, parts.seconds,
		temporal_duration_ns_per_second_text)
	total = temporal_decimal_add_scaled_integer(total, parts.milliseconds, '1000000')
	total = temporal_decimal_add_scaled_integer(total, parts.microseconds, '1000')
	total = temporal_decimal_add_scaled_integer(total, parts.nanoseconds, '1')
	return total
}
