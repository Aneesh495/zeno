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
}
