module veloscript_core

fn (mut runtime Runtime) temporal_instant_add_or_subtract_value(epoch Value, args []Value, operation string) !Value {
	argument := if args.len > 0 { args[0] } else { undefined_value() }
	duration := runtime.to_temporal_duration_parts(argument)!
	if runtime.throwing {
		return undefined_value()
	}
	if temporal_instant_duration_has_date_units(duration) {
		return runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.${operation} duration must not include calendar or day units')
	}
	delta := temporal_instant_duration_delta_nanoseconds(duration, operation)
	result_epoch := bigint_decimal_add_text(epoch.text, delta)
	return runtime.temporal_instant_object_from_epoch_text(result_epoch)
}

fn temporal_instant_duration_has_date_units(parts TemporalDurationParts) bool {
	return parts.years != 0 || parts.months != 0 || parts.weeks != 0 || parts.days != 0
}

fn temporal_instant_duration_delta_nanoseconds(parts TemporalDurationParts, operation string) string {
	total := temporal_duration_time_total_nanoseconds(parts)
	mut sign := temporal_duration_sign(parts)
	if operation == 'subtract' {
		sign = -sign
	}
	if sign < 0 {
		return bigint_decimal_sub_text('0', total)
	}
	return total
}
