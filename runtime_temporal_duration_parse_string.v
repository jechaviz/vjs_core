module veloscript_core

fn parse_temporal_duration_string(text string) ?TemporalDurationParts {
	source := text.to_upper()
	if source.len < 2 {
		return none
	}
	mut sign := 1.0
	mut index := 0
	if source[index] == `-` || source[index] == `+` {
		if source[index] == `-` {
			sign = -1
		}
		index++
	}
	if index >= source.len || source[index] != `P` {
		return none
	}
	index++
	mut in_time := false
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	mut seen := false
	for index < source.len {
		if source[index] == `T` {
			in_time = true
			index++
			continue
		}
		start := index
		for index < source.len
			&& (is_digit_byte(source[index]) || source[index] == `.` || source[index] == `,`) {
			index++
		}
		if start == index || index >= source.len {
			return none
		}
		raw := source[start..index]
		unit := source[index]
		index++
		seen = true
		if temporal_duration_text_has_decimal_separator(raw) {
			if index != source.len {
				return none
			}
			fraction := temporal_duration_fractional_time_unit(raw, unit, in_time) or {
				return none
			}
			temporal_duration_apply_fractional_time_unit(mut numbers, unit, fraction.whole,
				fraction.lower_nanoseconds, sign)
			continue
		}
		value := raw.f64() * sign
		match unit {
			`Y` {
				if in_time {
					return none
				}
				numbers[0] = value
			}
			`M` {
				if in_time {
					numbers[5] = value
				} else {
					numbers[1] = value
				}
			}
			`W` {
				if in_time {
					return none
				}
				numbers[2] = value
			}
			`D` {
				if in_time {
					return none
				}
				numbers[3] = value
			}
			`H` {
				if !in_time {
					return none
				}
				numbers[4] = value
			}
			`S` {
				if !in_time {
					return none
				}
				numbers[6] = value
			}
			else {
				return none
			}
		}
	}
	if !seen {
		return none
	}
	return temporal_duration_parts_from_numbers(numbers)
}

fn temporal_duration_text_has_decimal_separator(raw string) bool {
	return raw.contains('.') || raw.contains(',')
}

fn temporal_duration_fractional_time_unit(raw string, unit u8, in_time bool) ?TemporalDurationFraction {
	separator := temporal_duration_decimal_separator_index(raw) or { return none }
	whole_text := raw[..separator]
	fraction_text := raw[separator + 1..]
	if whole_text == '' || fraction_text == '' || fraction_text.len > 9 || !in_time {
		return none
	}
	scale := match unit {
		`H` { 3600000000000.0 }
		`M` { 60000000000.0 }
		`S` { 1000000000.0 }
		else { return none }
	}

	whole := whole_text.f64()
	fraction := ('0.' + fraction_text).f64()
	return TemporalDurationFraction{
		whole:             whole
		lower_nanoseconds: temporal_duration_round_positive(fraction * scale)
	}
}

fn temporal_duration_decimal_separator_index(raw string) ?int {
	mut found := -1
	for index := 0; index < raw.len; index++ {
		if raw[index] == `.` || raw[index] == `,` {
			if found != -1 {
				return none
			}
			found = index
		}
	}
	if found == -1 {
		return none
	}
	return found
}

fn temporal_duration_round_positive(value f64) i64 {
	return i64(value + 0.5)
}

fn temporal_duration_apply_fractional_time_unit(mut numbers []f64, unit u8, whole f64, lower_nanoseconds i64, sign f64) {
	match unit {
		`H` {
			numbers[4] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 5, sign)
		}
		`M` {
			numbers[5] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 6, sign)
		}
		`S` {
			numbers[6] = whole * sign
			temporal_duration_apply_subseconds(mut numbers, lower_nanoseconds, 7, sign)
		}
		else {}
	}
}

fn temporal_duration_apply_subseconds(mut numbers []f64, total_nanoseconds i64, start_field int, sign f64) {
	mut remaining := total_nanoseconds
	if start_field <= 5 {
		minutes := remaining / 60000000000
		numbers[5] = f64(minutes) * sign
		remaining %= 60000000000
	}
	if start_field <= 6 {
		seconds := remaining / 1000000000
		numbers[6] = f64(seconds) * sign
		remaining %= 1000000000
	}
	if start_field <= 7 {
		milliseconds := remaining / 1000000
		numbers[7] = f64(milliseconds) * sign
		remaining %= 1000000
	}
	microseconds := remaining / 1000
	numbers[8] = f64(microseconds) * sign
	numbers[9] = f64(remaining % 1000) * sign
}

fn is_digit_byte(ch u8) bool {
	return ch >= `0` && ch <= `9`
}
