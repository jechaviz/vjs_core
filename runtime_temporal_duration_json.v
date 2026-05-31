module veloscript_core

fn (mut runtime Runtime) temporal_duration_to_json_value(parts TemporalDurationParts) !Value {
	return string_value(temporal_duration_to_json_text(parts))
}

fn temporal_duration_to_json_text(parts TemporalDurationParts) string {
	sign := temporal_duration_sign(parts)
	mut out := if sign < 0 { '-P' } else { 'P' }
	mut has_date := false
	out, has_date = temporal_duration_append_text_part(out, has_date,
		temporal_duration_abs_integer_text(parts.years), 'Y')
	out, has_date = temporal_duration_append_text_part(out, has_date,
		temporal_duration_abs_integer_text(parts.months), 'M')
	out, has_date = temporal_duration_append_text_part(out, has_date,
		temporal_duration_abs_integer_text(parts.weeks), 'W')
	out, has_date = temporal_duration_append_text_part(out, has_date,
		temporal_duration_abs_integer_text(parts.days), 'D')
	time := temporal_duration_to_json_time_display(parts)
	time_text := temporal_duration_time_string(time, has_date, TemporalDurationStringOptions{
		precision:     temporal_duration_precision_auto
		increment:     1
		rounding_mode: 'trunc'
	})
	if time_text != '' {
		out += 'T' + time_text
	}
	if !has_date && time_text == '' {
		return 'PT0S'
	}
	return out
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
