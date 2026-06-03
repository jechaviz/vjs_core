module veloscript_core

fn temporal_duration_object_has_fields(value Value) bool {
	for name in temporal_duration_fields {
		if !stored_own_property_exists(value, name) {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) temporal_duration_parts_from_object_fields(value Value) !TemporalDurationParts {
	years := runtime.temporal_duration_own_number_field(value, 'years')!
	months := runtime.temporal_duration_own_number_field(value, 'months')!
	weeks := runtime.temporal_duration_own_number_field(value, 'weeks')!
	days := runtime.temporal_duration_own_number_field(value, 'days')!
	hours := runtime.temporal_duration_own_number_field(value, 'hours')!
	minutes := runtime.temporal_duration_own_number_field(value, 'minutes')!
	seconds := runtime.temporal_duration_own_number_field(value, 'seconds')!
	milliseconds := runtime.temporal_duration_own_number_field(value, 'milliseconds')!
	microseconds := runtime.temporal_duration_own_number_field(value, 'microseconds')!
	nanoseconds := runtime.temporal_duration_own_number_field(value, 'nanoseconds')!
	if runtime.throwing {
		return TemporalDurationParts{}
	}
	return runtime.temporal_duration_checked_part_values(TemporalDurationParts{
		years:        years
		months:       months
		weeks:        weeks
		days:         days
		hours:        hours
		minutes:      minutes
		seconds:      seconds
		milliseconds: milliseconds
		microseconds: microseconds
		nanoseconds:  nanoseconds
	})
}

fn (mut runtime Runtime) temporal_duration_own_number_field(value Value, name string) !f64 {
	field := temporal_duration_own_field(value, name)
	if field.kind != .number {
		runtime.throw_type_error('Temporal.Duration field ${name} is invalid')
		return 0
	}
	return field.number
}

fn temporal_duration_own_field(value Value, name string) Value {
	if field := value.fields[name] {
		return field
	}
	if field := value.hidden[name] {
		return field
	}
	return undefined_value()
}

fn (mut runtime Runtime) temporal_duration_parts_from_property_bag(value Value) !TemporalDurationParts {
	mut field_numbers := map[string]f64{}
	mut found := false
	for name in temporal_duration_property_bag_fields {
		field := runtime.object_get_property_value(value, name)!
		if runtime.throwing {
			return TemporalDurationParts{}
		}
		if field.kind == .undefined {
			continue
		}
		found = true
		number := runtime.to_number_value(field)!
		if runtime.throwing {
			return TemporalDurationParts{}
		}
		if !is_finite_number(number) || !is_integer_number(number) {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration property ${name} must be an integer')
			return TemporalDurationParts{}
		}
		field_numbers[name] = canonical_temporal_duration_number(number)
	}
	if !found {
		runtime.throw_type_error('Temporal.Duration property bag has no duration fields')
		return TemporalDurationParts{}
	}
	numbers := temporal_duration_numbers_from_field_map(field_numbers)
	return runtime.temporal_duration_checked_parts(numbers)
}

fn temporal_duration_numbers_from_field_map(field_numbers map[string]f64) []f64 {
	mut numbers := []f64{cap: temporal_duration_fields.len}
	for name in temporal_duration_fields {
		numbers << field_numbers[name] or { 0 }
	}
	return numbers
}

fn (mut runtime Runtime) temporal_duration_parts_from_string(text string) !TemporalDurationParts {
	parsed := parse_temporal_duration_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.Duration string')
		return TemporalDurationParts{}
	}
	return runtime.temporal_duration_checked_parts(temporal_duration_numbers(parsed))
}
