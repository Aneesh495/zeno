"""Independent integer/rational oracle for the installed scalar CLI."""
import random
import subprocess
from fractions import Fraction

LIMIT = 2**31
OPS = ("add", "radd", "sub", "rsub", "mul", "rmul", "div", "rdiv")
COMMAND = ["haxe", "-cp", "src", "--run", "zeno.math.ScalarMain"]


def clamp(raw):
    return max(-LIMIT, min(LIMIT - 1, raw))


def quotient(numerator, denominator):
    if denominator == 0:
        return LIMIT - 1 if numerator >= 0 else -LIMIT
    return clamp(int(Fraction(numerator, denominator)))


def result(op, raw, integer):
    if op in ("add", "radd"):
        return clamp(raw + integer * 65536)
    if op == "sub":
        return clamp(raw - integer * 65536)
    if op == "rsub":
        return clamp(integer * 65536 - raw)
    if op in ("mul", "rmul"):
        return clamp(raw * integer)
    if op == "div":
        return quotient(raw, integer)
    return quotient(integer * 2**32, raw)


def canonical(raw):
    whole, fraction = divmod(abs(raw), 65536)
    prefix = ("-" if raw < 0 else "") + str(whole)
    if not fraction:
        return prefix
    return prefix + "." + str(fraction * 5**16).zfill(16).rstrip("0")


def main():
    rng = random.Random(430)
    cases = []
    boundaries = (-LIMIT, -LIMIT + 1, -65536, -1, 0, 1, 65536, LIMIT - 1)
    integers = (-LIMIT, -65536, -32769, -1, 0, 1, 32768, 65536, LIMIT - 1)
    for raw in boundaries:
        for integer in integers:
            for op in OPS:
                cases.append((f"mixed\t{op}\t{raw}\t{integer}", result(op, raw, integer)))
    for _ in range(128):
        raw = rng.randrange(-LIMIT, LIMIT)
        integer = rng.randrange(-LIMIT, LIMIT)
        op = rng.choice(OPS)
        cases.append((f"mixed\t{op}\t{raw}\t{integer}", result(op, raw, integer)))
        cases.append((f"format\t{raw}", raw))
        cases.append((f"parse\t{canonical(raw)}", raw))
    decimals = ("0.0000152587890624", "-0.0000152587890625", "32768", "-32768",
                "99999999999999999999.99", "0.999999999999999999", "-123.456789")
    for decimal in decimals:
        cases.append((f"parse\t{decimal}", clamp(int(Fraction(decimal) * 65536))))
    invalid = ("format\t2147483648", "format\t-2147483649", "format\t1x", "format\t--1",
               "parse\t1e2", "parse\t1.", "parse\t" + "1"*129, "mixed\tunknown\t0\t1",
               "mixed\tadd\t0\t1.5", "mixed\tadd\t0", "format\t", "")
    commands = [line for line, _ in cases] + list(invalid)
    expected = [f"OK\t{raw}\t{canonical(raw)}" for _, raw in cases]
    expected += ["ERR\tinvalid scalar request"] * len(invalid)
    completed = subprocess.run(COMMAND + ["batch"], input="\n".join(commands) + "\n",
                               encoding="utf-8", capture_output=True, check=True, timeout=90)
    actual = completed.stdout.splitlines()
    if actual != expected:
        for i, (got, want) in enumerate(zip(actual, expected)):
            if got != want:
                raise AssertionError(f"case {i}: {commands[i]!r}: {got!r} != {want!r}")
        raise AssertionError(f"row count {len(actual)} != {len(expected)}")
    rejected = subprocess.run(COMMAND + ["format", "2147483648"], capture_output=True, timeout=30)
    if rejected.returncode != 2 or rejected.stdout:
        raise AssertionError("invalid single request was not rejected")
    print(f"Scalar CLI independent oracle: {len(cases)} valid cases, {len(invalid)+1} invalid controls")


if __name__ == "__main__":
    main()
