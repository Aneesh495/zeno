import haxe.Int64;

/** Standalone finite set partition mathematics over abstract integer labels. */
class PartitionLattice {
    public static inline var MAX_LABELS:Int = 10;

    public static function canonical(labels:Array<Int>):Array<Int> {
        if (labels.length > MAX_LABELS) throw "too many labels";
        var seen = new Map<Int, Int>();
        var result = [];
        var next = 0;
        for (label in labels) {
            if (!seen.exists(label)) {
                seen.set(label, next);
                next++;
            }
            result.push(seen.get(label));
        }
        return result;
    }

    public static function same(a:Array<Int>, b:Array<Int>):Bool {
        if (a.length != b.length) return false;
        for (i in 0...a.length) if (a[i] != b[i]) return false;
        return true;
    }

    static function checked(a:Array<Int>):Void {
        if (!same(a, canonical(a))) throw "expected canonical partition";
    }

    static function checkedPair(a:Array<Int>, b:Array<Int>):Void {
        checked(a);
        checked(b);
        if (a.length != b.length) throw "different finite ground sets";
    }

    public static function blocks(a:Array<Int>):Int {
        checked(a);
        var count = 0;
        for (x in a) if (x >= count) count = x + 1;
        return count;
    }

    /** Rank counts how many singleton classes were coalesced. */
    public static function rank(a:Array<Int>):Int {
        return a.length - blocks(a);
    }

    /** A refines B when each A-equivalence implies B-equivalence. */
    public static function refines(a:Array<Int>, b:Array<Int>):Bool {
        checkedPair(a, b);
        for (i in 0...a.length)
            for (j in (i + 1)...a.length)
                if (a[i] == a[j] && b[i] != b[j]) return false;
        return true;
    }

    public static function meet(a:Array<Int>, b:Array<Int>):Array<Int> {
        checkedPair(a, b);
        return canonical([for (i in 0...a.length) a[i] * a.length + b[i]]);
    }

    public static function join(a:Array<Int>, b:Array<Int>):Array<Int> {
        checkedPair(a, b);
        var labels = [for (i in 0...a.length) i];
        for (i in 0...a.length) {
            for (j in (i + 1)...a.length) {
                if (a[i] == a[j] || b[i] == b[j]) {
                    var sourceLabel = labels[j];
                    var targetLabel = labels[i];
                    if (sourceLabel != targetLabel) {
                        for (k in 0...labels.length)
                            if (labels[k] == sourceLabel) labels[k] = targetLabel;
                    }
                }
            }
        }
        return canonical(labels);
    }

    /** Bounded output enumeration in lexicographic restricted-growth order. */
    public static function enumerate(n:Int):Array<Array<Int>> {
        if (n < 0 || n > 7) throw "enumeration supports 0..7 labels";
        var out:Array<Array<Int>> = [];
        function visit(prefix:Array<Int>, maximum:Int):Void {
            if (prefix.length == n) {
                out.push(prefix.copy());
                return;
            }
            for (v in 0...(maximum + 2)) {
                prefix.push(v);
                visit(prefix, v > maximum ? v : maximum);
                prefix.pop();
            }
        }
        visit([], -1);
        return out;
    }

    /** Number of fine classes inside each coarse class of a comparable pair. */
    static function intervalBlocks(a:Array<Int>, b:Array<Int>):Array<Int> {
        var counts = [for (_ in 0...blocks(b)) 0];
        var seen = new Map<Int, Bool>();
        for (i in 0...a.length) {
            if (!seen.exists(a[i])) {
                seen.set(a[i], true);
                counts[b[i]]++;
            }
        }
        return counts;
    }

    /** Exact incidence-algebra Mobius coefficient of a finite interval.
        Incomparable pairs have zero incidence. */
    public static function mobius(a:Array<Int>, b:Array<Int>):Int {
        if (!refines(a,b)) return 0;
        var value = 1;
        for (count in intervalBlocks(a,b)) {
            for (i in 1...count) value *= -i;
        }
        return value;
    }

    static function binomial(n:Int, k:Int):Int {
        var result = 1;
        for (i in 1...(k+1)) result = Std.int(result * (n-i+1) / i);
        return result;
    }

    /** Exact number of saturated chains in an interval. Each coarse block
        merges its fine classes two at a time. Interleave different blocks'
        steps by a multinomial factor. The 10-label bound fits signed Int64. */
    public static function saturatedChains(a:Array<Int>, b:Array<Int>):Int64 {
        if (!refines(a,b)) return Int64.ofInt(0);
        var result = Int64.ofInt(1);
        var used = 0;
        for (count in intervalBlocks(a,b)) {
            var local = Int64.ofInt(1);
            for (j in 2...(count+1)) local *= Int64.ofInt(Std.int(j*(j-1)/2));
            var steps = count-1;
            result *= local * Int64.ofInt(binomial(used + steps, steps));
            used += steps;
        }
        return result;
    }

    /** Exact suffix mass for a partially labelled restricted-growth word. */
    static function suffixMass(remaining:Int, used:Int):Int {
        if (remaining == 0) return 1;
        return used*suffixMass(remaining-1, used) + suffixMass(remaining-1, used+1);
    }

    public static function count(n:Int):Int {
        if (n < 0 || n > MAX_LABELS) throw "count supports 0..10 labels";
        return suffixMass(n, 0);
    }

    /** Lexicographic ordinal without materializing the partition population. */
    public static function ordinal(a:Array<Int>):Int {
        checked(a);
        var used = 0;
        var rank = 0;
        for (i in 0...a.length) {
            var remaining = a.length-i-1;
            for (v in 0...a[i])
                rank += suffixMass(remaining, v == used ? used+1 : used);
            if (a[i] == used) used++;
        }
        return rank;
    }

    public static function fromOrdinal(n:Int, index:Int):Array<Int> {
        if (index < 0 || index >= count(n)) throw "ordinal outside population";
        var used = 0;
        var out:Array<Int> = [];
        for (i in 0...n) {
            var remaining = n-i-1;
            var found = false;
            for (v in 0...(used+1)) {
                var nextUsed = v == used ? used+1 : used;
                var mass = suffixMass(remaining, nextUsed);
                if (index < mass) {
                    out.push(v);
                    used = nextUsed;
                    found = true;
                    break;
                }
                index -= mass;
            }
            if (!found) throw "ordinal invariant";
        }
        return out;
    }

    /** Integer partitions (not set partitions): preserve the largest square
     * while complementing the two residual rectangles independently.
     * The signed area sum of the pair is side*(rows+columns).
     * Synthetic widths only; no physical shape or runtime input. */
    public static function durfeeComplement(widths:Array<Int>, columns:Int):Array<Int> {
        if (widths.length > 20 || columns < 0 || columns > 20) throw "rectangle bound";
        var side = 0;
        var previous = columns;
        for (i in 0...widths.length) {
            var width = widths[i];
            if (width < 0 || width > previous) throw "nonincreasing row widths required";
            if (width > i) side++;
            previous = width;
        }
        var result:Array<Int> = [];
        for (i in 0...side) result.push(columns + side - widths[side-1-i]);
        for (i in side...widths.length) result.push(side - widths[widths.length-1-(i-side)]);
        return result;
    }

    /** A residual rectangle's self-complementary boundary is a palindrome.
     * Both dimensions odd are impossible; otherwise the half-boundary
     * chooses floor(rows/2) positions. The two residual counts multiply. */
    public static function durfeeComplementFixedCount(rows:Int, columns:Int, side:Int):Int {
        if (rows < 0 || rows > 20 || columns < 0 || columns > 20 ||
            side < 0 || side > rows || side > columns) throw "rectangle bound";
        return fixedRectangle(side, columns-side) * fixedRectangle(rows-side, side);
    }

    static function fixedRectangle(rows:Int, columns:Int):Int {
        if (rows % 2 == 1 && columns % 2 == 1) return 0;
        var n = Std.int((rows+columns)/2);
        var k = Std.int(rows/2);
        var count = 1;
        for (i in 1...(k+1)) count = Std.int(count*(n-k+i)/i);
        return count;
    }
}
