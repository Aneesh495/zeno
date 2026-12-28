import zeno.math.FPNumber;

class FixedScalarProof {
    static function check(ok: Bool, name: String): Void {
        if (!ok) throw "fixed scalar saturation: " + name;
    }

    public static function main(): Void {
        check(FPNumber.fromInt(32768) == FPNumber.MAX_VALUE, "positive integer limit");
        check(FPNumber.fromInt(-32769) == FPNumber.MIN_VALUE, "negative integer limit");
        check(FPNumber.fromInt(1000000) == FPNumber.MAX_VALUE, "large integer");
        check(FPNumber.fromInt(-1000000) == FPNumber.MIN_VALUE, "large negative integer");
        check(FPNumber.fromInt(32767).toInt() == 32767, "largest in-range integer");
        check(FPNumber.fromInt(-32768) == FPNumber.MIN_VALUE, "smallest in-range integer");
        check(FPNumber.fromFloat(32768.0) == FPNumber.MAX_VALUE, "positive float limit");
        check(FPNumber.fromFloat(-32769.0) == FPNumber.MIN_VALUE, "negative float limit");
        check(FPNumber.fromFloat(1e20) == FPNumber.MAX_VALUE, "finite enormous float");
        check(FPNumber.fromFloat(-1e20) == FPNumber.MIN_VALUE, "finite negative enormous float");
        check(FPNumber.fromFloat(-1.5).getRaw() == -98304, "ordinary fractional conversion");
        check(-FPNumber.MIN_VALUE == FPNumber.MAX_VALUE, "min raw negation saturates");
        check(-FPNumber.ONE == FPNumber.fromInt(-1), "ordinary negation");
        Sys.println("Fixed scalar saturation: 13 controls passed");
    }
}
