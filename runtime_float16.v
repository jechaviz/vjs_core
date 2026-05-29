module veloscript_core

import math

fn math_f16round_value(value f64) f64 {
	return f16_value_from_bits(f16_bits_from_f64(value))
}

fn f16_bits_from_f64(value f64) u16 {
	bits := math.f64_bits(value)
	sign := u16((bits >> 48) & u64(0x8000))
	exp64 := int((bits >> 52) & u64(0x7ff))
	frac64 := bits & u64(0x000f_ffff_ffff_ffff)
	if exp64 == 0x7ff {
		if frac64 == 0 {
			return sign | u16(0x7c00)
		}
		return sign | u16(0x7e00)
	}
	if exp64 == 0 {
		return sign
	}
	exponent := exp64 - 1023
	significand := (u64(1) << 52) | frac64
	if exponent > 15 {
		return sign | u16(0x7c00)
	}
	if exponent < -25 {
		return sign
	}
	mut exp16 := exponent + 15
	if exp16 <= 0 {
		rounded := f16_round_shift_even(significand, 43 - exp16)
		if rounded == 0 {
			return sign
		}
		if rounded >= 0x400 {
			return sign | u16(0x0400)
		}
		return sign | u16(rounded)
	}
	mut rounded_sig := f16_round_shift_even(significand, 42)
	if rounded_sig == 0x800 {
		exp16++
		rounded_sig = 0x400
	}
	if exp16 >= 31 {
		return sign | u16(0x7c00)
	}
	return sign | u16(u32(exp16) << 10) | u16(rounded_sig & u64(0x3ff))
}

fn f16_round_shift_even(value u64, shift int) u64 {
	amount := u32(shift)
	quotient := value >> amount
	remainder_mask := (u64(1) << amount) - u64(1)
	remainder := value & remainder_mask
	halfway := u64(1) << (amount - 1)
	if remainder > halfway || (remainder == halfway && (quotient & u64(1)) == 1) {
		return quotient + 1
	}
	return quotient
}

fn f16_value_from_bits(raw u16) f64 {
	sign := if (raw & u16(0x8000)) != 0 { -1.0 } else { 1.0 }
	exp := int((raw >> 10) & u16(0x1f))
	frac := int(raw & u16(0x03ff))
	if exp == 0 {
		if frac == 0 {
			if sign < 0 {
				return -0.0
			}
			return 0.0
		}
		return sign * (f64(frac) / 1024.0) * math.pow(2.0, -14.0)
	}
	if exp == 31 {
		if frac == 0 {
			return sign * math.inf(1)
		}
		return math.nan()
	}
	return sign * (1.0 + f64(frac) / 1024.0) * math.pow(2.0, f64(exp - 15))
}
