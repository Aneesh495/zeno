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

## Exact decimal interchange

`FPNumber.fromDecimal(text)` accepts at most 128 ASCII characters:
an optional sign, one or more integer digits, and an optional dot followed
by one or more fractional digits. Whitespace, exponents, non-ASCII digits,
nonfinite spellings and incomplete forms are rejected. Valid text is
quantized toward zero and saturated; malformed input never becomes a
numeric result merely because the magnitude already exceeds the range.

The fractional conversion uses a right-to-left integer recurrence. If
the next suffix contributes raw fraction `q`, incorporating the digit
`d` gives floor((65536 × d + q) / 10). Nested floors for nonnegative
integer division preserve the exact final floor. The accumulator cannot
exceed 65535. No floating-point conversion is used.

`toDecimal()` emits the exact canonical decimal, without redundant zeroes
or a negative zero. Fractional digits are generated from the remainder
modulo 65536, terminating within 16 digits because the denominator is
2^16. Thus every raw value roundtrips exactly through this representation,
including the negative endpoint. `toString()` retains its existing
formatting behavior for compatibility.

The scalar proof also checks literal parse/format pairs, malformed inputs
and 512 deterministic signed raw roundtrips on both supported test targets.

## Local calculator and standalone source package

The local Haxe interpreter supports direct scalar commands:

```sh
haxe -cp src --run zeno.math.ScalarMain parse -1.25
haxe -cp src --run zeno.math.ScalarMain format 65535
haxe -cp src --run zeno.math.ScalarMain mixed mul 1 65536
```

Each result is two tab-separated columns: the raw signed integer and its
exact canonical decimal. The mixed command takes an operation, raw integer
and full signed integer; supported names are add, radd, sub, rsub, mul,
rmul, div and rdiv. Invalid single requests exit with status 2.
Batch mode consumes tab-separated command lines from standard input and
returns one OK result or ERR diagnostic per line, preserving order.

Run the independent rational oracle, or build and verify the reproducible
source-only package with Haxe 4.3.3 and Python 3:

```sh
python3 tests/verify_scalar_cli.py
python3 scripts/package_scalar.py scalar.zip
python3 -m zipfile -e scalar.zip scalar-installed
cd scalar-installed
sha256sum -c SHA256SUMS
haxe -cp src -cp tests/haxe -main FixedScalarProof --interp
python3 tests/verify_scalar_cli.py
```

This is an offline scalar tool, not a simulation or networking CLI.
