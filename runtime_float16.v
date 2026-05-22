module veloscript_core

import math

fn math_f16round_value(value f64) f64 {
	return f16_value_from_bits(f16_bits_from_f64(value))
}

fn f16_bits_from_f64(value f64) u16 {
	number := f32(value)
	bits := math.f32_bits(number)
	sign := u16((bits >> 16) & 0x8000)
	exp32 := int((bits >> 23) & 0xff)
	mant32 := bits & u32(0x7fffff)
	if exp32 == 0xff {
		if mant32 == 0 {
			return sign | u16(0x7c00)
		}
		return sign | u16(0x7e00)
	}
	mut exp16 := exp32 - 127 + 15
	if exp16 <= 0 {
		if exp16 < -10 {
			return sign
		}
		mant := mant32 | u32(0x800000)
		shift := u32(14 - exp16)
		rounded := (mant + (u32(1) << (shift - 1))) >> shift
		return sign | u16(rounded)
	}
	mut rounded_mant := mant32 + u32(0x1000)
	if (rounded_mant & u32(0x800000)) != 0 {
		rounded_mant = 0
		exp16++
	}
	if exp16 >= 31 {
		return sign | u16(0x7c00)
	}
	return sign | u16(u32(exp16) << 10) | u16(rounded_mant >> 13)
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
