module veloscript_core

import math

fn date_utc_ms_from_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	return date_ms_from_parts(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value, true)
}

fn date_ms_from_full_year_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	return date_ms_from_parts(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value, false)
}

fn date_ms_from_parts(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64, apply_two_digit_year_offset bool) f64 {
	if !date_parts_are_finite(year_value, month_value, day_value, hour_value, minute_value,
		second_value, milli_value) {
		return math.nan()
	}
	mut year := date_trunc_to_i64(year_value)
	if apply_two_digit_year_offset && year >= 0 && year <= 99 {
		year += 1900
	}
	utc_year, month := normalized_utc_year_month_i64(year, date_trunc_to_i64(month_value))
	day := date_trunc_to_i64(day_value)
	days := date_days_from_unix_epoch_i64(utc_year, month, day)
	return f64(days) * 86_400_000.0 +
		date_make_time_ms(hour_value, minute_value, second_value, milli_value)
}

fn date_make_time_ms(hour_value f64, minute_value f64, second_value f64, milli_value f64) f64 {
	return math.trunc(hour_value) * 3_600_000.0 + math.trunc(minute_value) * 60_000.0 +
		math.trunc(second_value) * 1_000.0 + math.trunc(milli_value)
}

fn date_trunc_to_i64(value f64) i64 {
	return i64(math.trunc(value))
}

fn date_days_from_unix_epoch_i64(year i64, month i64, day i64) i64 {
	mut adjusted_year := year
	if month <= 2 {
		adjusted_year--
	}
	era := date_floor_div_i64(adjusted_year, 400)
	year_of_era := adjusted_year - era * 400
	month_phase := if month > 2 { month - 3 } else { month + 9 }
	day_of_year := (153 * month_phase + 2) / 5 + day - 1
	day_of_era := year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year
	return era * 146097 + day_of_era - 719468
}

fn date_floor_div_i64(a i64, b i64) i64 {
	mut quotient := a / b
	remainder := a % b
	if remainder != 0 && (remainder < 0) != (b < 0) {
		quotient--
	}
	return quotient
}

fn date_parts_are_finite(year_value f64, month_value f64, day_value f64, hour_value f64, minute_value f64, second_value f64, milli_value f64) bool {
	return is_finite_number(year_value) && is_finite_number(month_value)
		&& is_finite_number(day_value) && is_finite_number(hour_value)
		&& is_finite_number(minute_value) && is_finite_number(second_value)
		&& is_finite_number(milli_value)
}

fn normalized_utc_year_month_i64(year i64, month_index i64) (i64, i64) {
	mut normalized_year := year + month_index / 12
	mut normalized_month := month_index % 12
	if normalized_month < 0 {
		normalized_month += 12
		normalized_year--
	}
	return normalized_year, normalized_month + 1
}
