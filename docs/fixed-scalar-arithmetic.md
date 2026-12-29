# Q16.16 scalar arithmetic contract

A raw signed 32-bit value represents that integer divided by 65,536. The
representable closed range is [-32768, 32767 + 65535/65536]. Conversion from
an integer saturates to that range; it is not an intermediate conversion
for mixed arithmetic.

For raw value `r` and signed 32-bit integer `n`, the mixed operators use
these exact raw results, saturating only after the operation.

| Expression | Raw mathematical result before saturation |
|---|---|
| fixed + n, n + fixed | r + n × 65536 |
| fixed - n | r - n × 65536 |
| n - fixed | n × 65536 - r |
| fixed × n, n × fixed | r × n |
| fixed / n | r / n, truncated toward zero |
| n / fixed | n × 4294967296 / r, truncated toward zero |

A zero divisor returns the maximum raw value for a nonnegative dividend
(including zero), or the minimum raw value for a negative dividend.
Products and sums fit a signed 64-bit intermediate. The reverse quotient
requires a special guard for the signed 64-bit minimum divided by -1;
the positive result is outside the Q16.16 range and saturates directly.
Existing fixed/fixed multiplication rounds downward by arithmetic shift;
fixed/fixed division truncates toward zero. Explicitly calling fromInt
before a fixed/fixed calculation remains a separate, saturating conversion.

For example, the raw value 1 multiplied by 65536 gives raw 65536 (1.0).
The same value divided by 65536 gives raw 0. Cancellation can recover a
representable result even when the integer operand itself cannot be
represented as Q16.16.

Run the isolated native scalar proof:

```sh
haxe -cp src -cp tests/haxe -main FixedScalarProof --interp
```

The table contains 99 independent raw/integer pairs and eight operator
checks per pair. It includes signed extrema, exact integer limits,
zero divisors, cancellation and signed division. Literal expectations
were calculated using unbounded integer arithmetic.
