// Myriorama
// Copyright © 2026 Maciej Bartosiak
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

/// Probability distributions and the special functions behind them.
enum Distributions {
	/// The tolerance iterative functions stop at.
	static let tolerance = 0.0000001

	static func factorial(_ n: Double) -> Double {
		Foundation.exp(Foundation.lgamma(n + 1)).rounded()
	}

	/// ln C(n, k).
	static func logCombinations(_ n: Double, _ k: Double) -> Double {
		Foundation.lgamma(n + 1) - Foundation.lgamma(k + 1) - Foundation.lgamma(n - k + 1)
	}

	/// Standard normal distribution function.
	static func normal(_ z: Double) -> Double {
		0.5 * Foundation.erfc(-z / 2.0.squareRoot())
	}

	/// The z with `normal(z) == p`: a rational approximation polished by
	/// Newton steps.
	static func inverseNormal(_ p: Double) -> Double {
		let a = [-3.969683028665376e+01, 2.209460984245205e+02, -2.759285104469687e+02, 1.383577518672690e+02, -3.066479806614716e+01, 2.506628277459239e+00]
		let b = [-5.447609879822406e+01, 1.615858368580409e+02, -1.556989798598866e+02, 6.680131188771972e+01, -1.328068155288572e+01]
		let c = [-7.784894002430293e-03, -3.223964580411365e-01, -2.400758277161838e+00, -2.549732539343734e+00, 4.374664141464968e+00, 2.938163982698783e+00]
		let d = [7.784695709041462e-03, 3.224671290700398e-01, 2.445134137142996e+00, 3.754408661907416e+00]
		var z: Double
		if p < 0.02425 {
			let q = (-2 * Foundation.log(p)).squareRoot()
			z = (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1)
		} else if p > 1 - 0.02425 {
			let q = (-2 * Foundation.log(1 - p)).squareRoot()
			z = -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q + c[5]) / ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1)
		} else {
			let q = p - 0.5
			let r = q * q
			z = (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) * q / (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1)
		}
		for _ in 0..<3 {
			let density = Foundation.exp(-z * z / 2) / (2 * Double.pi).squareRoot()
			guard density > 0 else {
				break
			}
			z -= (normal(z) - p) / density
		}
		return z
	}

	/// Regularized lower incomplete gamma function P(a, x).
	static func lowerGamma(_ a: Double, _ x: Double) -> Double {
		if x <= 0 {
			return 0
		}
		if x < a + 1 {
			// Series.
			var term = 1 / a
			var sum = term
			var n = a
			for _ in 0..<1000 {
				n += 1
				term *= x / n
				sum += term
				if Swift.abs(term) < Swift.abs(sum) * 1e-16 {
					break
				}
			}
			return sum * Foundation.exp(-x + a * Foundation.log(x) - Foundation.lgamma(a))
		}
		return 1 - upperGammaFraction(a, x)
	}

	/// Q(a, x) by a continued fraction (Lentz), for x ≥ a + 1.
	private static func upperGammaFraction(_ a: Double, _ x: Double) -> Double {
		let tiny = 1e-300
		var b = x + 1 - a
		var c = 1 / tiny
		var d = 1 / b
		var h = d
		for i in 1..<1000 {
			let an = -Double(i) * (Double(i) - a)
			b += 2
			d = an * d + b
			if Swift.abs(d) < tiny {
				d = tiny
			}
			c = b + an / c
			if Swift.abs(c) < tiny {
				c = tiny
			}
			d = 1 / d
			let delta = d * c
			h *= delta
			if Swift.abs(delta - 1) < 1e-16 {
				break
			}
		}
		return Foundation.exp(-x + a * Foundation.log(x) - Foundation.lgamma(a)) * h
	}

	/// Regularized incomplete beta function I_x(a, b).
	static func incompleteBeta(_ x: Double, _ a: Double, _ b: Double) -> Double {
		if x <= 0 {
			return 0
		}
		if x >= 1 {
			return 1
		}
		let front = Foundation.exp(Foundation.lgamma(a + b) - Foundation.lgamma(a) - Foundation.lgamma(b) + a * Foundation.log(x) + b * Foundation.log(1 - x))
		if x < (a + 1) / (a + b + 2) {
			return front * betaFraction(x, a, b) / a
		}
		return 1 - front * betaFraction(1 - x, b, a) / b
	}

	/// The continued fraction of the incomplete beta function (Lentz).
	private static func betaFraction(_ x: Double, _ a: Double, _ b: Double) -> Double {
		let tiny = 1e-300
		var c = 1.0
		var d = 1 - (a + b) * x / (a + 1)
		if Swift.abs(d) < tiny {
			d = tiny
		}
		d = 1 / d
		var h = d
		for m in 1..<1000 {
			let m = Double(m)
			var an = m * (b - m) * x / ((a + 2 * m - 1) * (a + 2 * m))
			d = 1 + an * d
			d = Swift.abs(d) < tiny ? 1 / tiny : 1 / d
			c = 1 + an / c
			if Swift.abs(c) < tiny {
				c = tiny
			}
			h *= d * c
			an = -(a + m) * (a + b + m) * x / ((a + 2 * m) * (a + 2 * m + 1))
			d = 1 + an * d
			d = Swift.abs(d) < tiny ? 1 / tiny : 1 / d
			c = 1 + an / c
			if Swift.abs(c) < tiny {
				c = tiny
			}
			let delta = d * c
			h *= delta
			if Swift.abs(delta - 1) < 1e-16 {
				break
			}
		}
		return h
	}

	/// Probability that a χ² variable exceeds x.
	static func chiSquareTail(_ x: Double, df: Double) -> Double {
		x <= 0 ? 1 : 1 - lowerGamma(df / 2, x / 2)
	}

	/// Probability that an F variable exceeds x.
	static func fTail(_ x: Double, df1: Double, df2: Double) -> Double {
		x <= 0 ? 1 : incompleteBeta(df2 / (df2 + df1 * x), df2 / 2, df1 / 2)
	}

	/// Probability that a t variable exceeds x (one tail).
	static func tTail(_ x: Double, df: Double) -> Double {
		guard x > 0 else {
			return 1 - tTail(-x, df: df)
		}
		return 0.5 * incompleteBeta(df / (df + x * x), df / 2, 0.5)
	}

	/// Type 0: the probability of exceeding x. Type 1: x is a probability,
	/// and the result is the value exceeded with that probability, found by
	/// halving in at most 100 steps.
	static func tail(type: Double, x: Double, _ tail: (Double) -> Double) throws(CalcFailure) -> Double {
		switch type {
		case 0:
			guard x >= 0 else {
				throw .error
			}
			return tail(x)
		case 1:
			guard x > 0, x < 1 else {
				throw .error
			}
			var low = 0.0
			var high = 1.0
			while tail(high) > x {
				high *= 2
				if high > 1e10 {
					throw .error
				}
			}
			for _ in 0..<100 {
				let middle = (low + high) / 2
				let probability = tail(middle)
				if Swift.abs(probability - x) < tolerance * 1e-3 || high - low < tolerance * 1e-6 {
					return middle
				}
				if probability > x {
					low = middle
				} else {
					high = middle
				}
			}
			let middle = (low + high) / 2
			guard Swift.abs(tail(middle) - x) < tolerance else {
				throw .error
			}
			return middle
		default:
			throw .error
		}
	}
}
