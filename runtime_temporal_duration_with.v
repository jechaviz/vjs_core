module veloscript_core

fn (mut runtime Runtime) temporal_duration_with_value(base_parts TemporalDurationParts, args []Value) !Value {
	fields := if args.len > 0 { args[0] } else { undefined_value() }
	if !is_ecmascript_object_value(fields) {
		return runtime.throw_type_error('Temporal.Duration.prototype.with argument must be an object')
	}
	replacements := runtime.temporal_duration_partial_field_numbers(fields)!
	if runtime.throwing {
		return undefined_value()
	}
	mut numbers := temporal_duration_numbers(base_parts)
	for index, name in temporal_duration_fields {
		if value := replacements[name] {
			numbers[index] = value
		}
	}
	parts := runtime.temporal_duration_checked_parts(numbers)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_duration_object(parts, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_duration_partial_field_numbers(fields Value) !map[string]f64 {
	mut result := map[string]f64{}
	for name in temporal_duration_property_bag_fields {
		value := runtime.object_get_property_value(fields, name)!
		if runtime.throwing {
			return result
		}
		if value.kind == .undefined {
			continue
		}
		number := runtime.to_number_value(value)!
		if runtime.throwing {
			return result
		}
		if !is_finite_number(number) || !is_integer_number(number) {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration.prototype.with ${name} must be an integer')
			return result
		}
		result[name] = canonical_temporal_duration_number(number)
	}
	if result.len == 0 {
		runtime.throw_type_error('Temporal.Duration.prototype.with argument has no duration fields')
	}
	return result
}

fn temporal_duration_sign(parts TemporalDurationParts) int {
	mut sign := temporal_duration_first_non_zero_sign(parts.years)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.months)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.weeks)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.days)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.hours)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.minutes)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.seconds)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.milliseconds)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.microseconds)
	if sign != 0 {
		return sign
	}
	sign = temporal_duration_first_non_zero_sign(parts.nanoseconds)
	if sign != 0 {
		return sign
	}
	return 0
}

fn temporal_duration_first_non_zero_sign(value f64) int {
	if value < 0 {
		return -1
	}
	if value > 0 {
		return 1
	}
	return 0
}
