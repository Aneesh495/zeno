package zeno.math;

import haxe.Int64;
import haxe.io.Eof;

/**
 * Local Q16.16 scalar calculator. Inputs and outputs are exact text;
 * this entry point does not load any simulation or network subsystem.
 */
class ScalarMain {
    static function signedInt(text: String): Int {
        if (text.length < 1 || text.length > 11) throw "invalid signed integer";
        var negative = text.charAt(0) == "-";
        var start = negative || text.charAt(0) == "+" ? 1 : 0;
        if (start == text.length) throw "invalid signed integer";
        var acc = Int64.ofInt(0);
        var limit = negative ? Int64.make(0, 0x80000000) : Int64.ofInt(2147483647);
        for (i in start...text.length) {
            var digit = text.charCodeAt(i) - 48;
            if (digit < 0 || digit > 9) throw "invalid signed integer";
            acc = Int64.add(Int64.mul(acc, Int64.ofInt(10)), Int64.ofInt(digit));
            if (Int64.compare(acc, limit) > 0) throw "signed integer out of range";
        }
        if (negative) acc = Int64.neg(acc);
        return Int64.toInt(acc);
    }

    static function execute(args: Array<String>): FPNumber {
        if (args.length == 2 && args[0] == "parse") return FPNumber.fromDecimal(args[1]);
        if (args.length == 2 && args[0] == "format") return FPNumber.fromRaw(signedInt(args[1]));
        if (args.length != 4 || args[0] != "mixed") throw "invalid scalar command";
        var fixed = FPNumber.fromRaw(signedInt(args[2]));
        var integer = signedInt(args[3]);
        return switch (args[1]) {
            case "add": fixed + integer;
            case "radd": integer + fixed;
            case "sub": fixed - integer;
            case "rsub": integer - fixed;
            case "mul": fixed * integer;
            case "rmul": integer * fixed;
            case "div": fixed / integer;
            case "rdiv": integer / fixed;
            default: throw "unknown mixed operator";
        }
    }

    static function render(value: FPNumber): String {
        return Std.string(value.getRaw()) + "\t" + value.toDecimal();
    }

    public static function main(): Void {
        var args = Sys.args();
        if (args.length == 1 && args[0] == "batch") {
            var input = Sys.stdin();
            while (true) {
                var line: String;
                try {
                    line = input.readLine();
                } catch (_: Eof) {
                    break;
                }
                try {
                    if (line.length > 512) throw "scalar request too long";
                    Sys.println("OK\t" + render(execute(line.split("\t"))));
                } catch (error: Dynamic) {
                    Sys.println("ERR\tinvalid scalar request");
                }
            }
            return;
        }
        try {
            Sys.println(render(execute(args)));
        } catch (error: Dynamic) {
            Sys.stderr().writeString("Invalid scalar request\n");
            Sys.exit(2);
        }
    }
}
