module veloscript_core

import math
import math.big

const math_sum_precise_count_limit = 9007199254740992.0
const math_sum_precise_fraction_bits = 52
const math_sum_precise_precision_bits = 53
const math_sum_precise_exponent_bias = 1023
const math_sum_precise_min_normal_exponent = -1022
const math_sum_precise_max_normal_exponent = 1023

struct MathSumPreciseAccumulator {
mut:
	exact_sum    big.Integer
	exact_scale  int
	exact_active bool
	finite       bool
	plus_inf     bool
	minus_inf    bool
	not_a_number bool
}

struct MathSumPreciseFiniteBits {
	significand u64
	exponent    int
	negative    bool
}

fn (mut runtime Runtime) math_sum_precise_values(values []Value) !Value {
	if values.len == 0 || values[0].kind in [.undefined, .null] {
		return runtime.throw_type_error('Math.sumPrecise items is not object coercible')
	}
	mut record := runtime.iterator_get_iterator(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	mut acc := MathSumPreciseAccumulator{}
	mut count := 0
	for {
		step := runtime.iterator_step_value(record)!
		record = IteratorDirectRecord{
			iterator: record.iterator
			next:     step.next
		}
		if runtime.throwing {
			return undefined_value()
		}
		if step.done {
			return acc.value()
		}
		count++
		if f64(count) >= math_sum_precise_count_limit {
			runtime.throw_js_error('RangeError', 'Math.sumPrecise item count exceeds limit')
			runtime.iterator_close_record_preserving_throw(record)
			return undefined_value()
		}
		if step.value.kind != .number {
			runtime.throw_type_error('Math.sumPrecise items must be numbers')
			runtime.iterator_close_record_preserving_throw(record)
			return undefined_value()
		}
		acc.add(step.value.number)
	}
	return acc.value()
}

fn (mut acc MathSumPreciseAccumulator) add(number f64) {
	if acc.not_a_number {
		return
	}
	if is_nan_number(number) {
		acc.not_a_number = true
		return
	}
	if number == math.inf(1) {
		if acc.minus_inf {
			acc.not_a_number = true
			return
		}
		acc.plus_inf = true
		return
	}
	if number == math.inf(-1) {
		if acc.plus_inf {
			acc.not_a_number = true
			return
		}
		acc.minus_inf = true
		return
	}
	if acc.plus_inf || acc.minus_inf {
		return
	}
	if is_negative_zero_number(number) {
		return
	}
	acc.finite = true
	if number != 0 {
		acc.add_exact(number)
	}
}

fn (mut acc MathSumPreciseAccumulator) add_exact(number f64) {
	parts := math_sum_precise_finite_bits(number)
	mut term := big.integer_from_u64(parts.significand)
	if parts.negative {
		term = term.neg()
	}
	if !acc.exact_active {
		acc.exact_sum = term
		acc.exact_scale = parts.exponent
		acc.exact_active = true
		return
	}
	if parts.exponent < acc.exact_scale {
		acc.exact_sum = acc.exact_sum.left_shift(u32(acc.exact_scale - parts.exponent))
		acc.exact_scale = parts.exponent
	}
	shift := parts.exponent - acc.exact_scale
	if shift > 0 {
		term = term.left_shift(u32(shift))
	}
	acc.exact_sum = acc.exact_sum + term
}

fn (acc MathSumPreciseAccumulator) value() Value {
	if acc.not_a_number {
		return nan_value()
	}
	if acc.plus_inf {
		return positive_infinity_value()
	}
	if acc.minus_inf {
		return negative_infinity_value()
	}
	if !acc.finite {
		return number_value(-0.0)
	}
	if !acc.exact_active || acc.exact_sum.signum == 0 {
		return number_value(0.0)
	}
	return number_value(math_sum_precise_exact_to_f64(acc.exact_sum, acc.exact_scale))
}

fn math_sum_precise_finite_bits(value f64) MathSumPreciseFiniteBits {
	raw := math.f64_bits(value)
	raw_exponent := int((raw >> math_sum_precise_fraction_bits) & u64(0x7ff))
	fraction := raw & u64(0x000f_ffff_ffff_ffff)
	if raw_exponent == 0 {
		return MathSumPreciseFiniteBits{
			significand: fraction
			exponent:    -1074
			negative:    (raw >> 63) != 0
		}
	}
	return MathSumPreciseFiniteBits{
		significand: (u64(1) << math_sum_precise_fraction_bits) | fraction
		exponent:    raw_exponent - math_sum_precise_exponent_bias - math_sum_precise_fraction_bits
		negative:    (raw >> 63) != 0
	}
}

fn math_sum_precise_exact_to_f64(exact big.Integer, scale int) f64 {
	sign_negative := exact.signum < 0
	absolute := exact.abs()
	exponent := absolute.bit_len() - 1 + scale
	if exponent < math_sum_precise_min_normal_exponent {
		return math_sum_precise_subnormal_to_f64(absolute, scale, sign_negative)
	}
	rounded := math_sum_precise_round_integer_shift_even(absolute,
		absolute.bit_len() - math_sum_precise_precision_bits)
	mut significand := rounded
	mut adjusted_exponent := exponent
	if significand.bit_len() > math_sum_precise_precision_bits {
		significand = significand.right_shift(1)
		adjusted_exponent++
	}
	if adjusted_exponent > math_sum_precise_max_normal_exponent {
		return if sign_negative { math.inf(-1) } else { math.inf(1) }
	}
	significand_u64 := math_sum_precise_big_to_u64(significand)
	fraction := significand_u64 - (u64(1) << math_sum_precise_fraction_bits)
	return math_sum_precise_f64_from_parts(sign_negative,
		adjusted_exponent + math_sum_precise_exponent_bias, fraction)
}

fn math_sum_precise_subnormal_to_f64(absolute big.Integer, scale int, sign_negative bool) f64 {
	rounded := math_sum_precise_round_integer_shift_even(absolute, -(scale + 1074))
	if rounded.signum == 0 {
		return if sign_negative { negative_zero_number() } else { 0.0 }
	}
	if rounded.bit_len() > math_sum_precise_fraction_bits {
		return math_sum_precise_f64_from_parts(sign_negative, 1, 0)
	}
	return math_sum_precise_f64_from_parts(sign_negative, 0,
		math_sum_precise_big_to_u64(rounded))
}

fn math_sum_precise_round_integer_shift_even(value big.Integer, shift int) big.Integer {
	if shift <= 0 {
		return value.left_shift(u32(-shift))
	}
	mut quotient := value.right_shift(u32(shift))
	if !value.get_bit(u32(shift - 1)) {
		return quotient
	}
	if math_sum_precise_has_lower_bits(value, shift - 1) || quotient.get_bit(0) {
		quotient = quotient + big.one_int
	}
	return quotient
}

fn math_sum_precise_has_lower_bits(value big.Integer, count int) bool {
	for index in 0 .. count {
		if value.get_bit(u32(index)) {
			return true
		}
	}
	return false
}

fn math_sum_precise_big_to_u64(value big.Integer) u64 {
	bytes, _ := value.bytes()
	mut out := u64(0)
	for byte in bytes {
		out = (out << 8) | u64(byte)
	}
	return out
}

fn math_sum_precise_f64_from_parts(sign_negative bool, exponent int, fraction u64) f64 {
	sign := if sign_negative { u64(1) << 63 } else { u64(0) }
	return math.f64_from_bits(sign | (u64(exponent) << math_sum_precise_fraction_bits) | fraction)
}
