import zeno.core.BitSet;

@:access(zeno.core.BitSet)
class BitSetProof {
    static function check(value:Bool, label:String):Void {
        if (!value) throw label;
    }

    static function main():Void {
        var short = new BitSet(32);
        var long = new BitSet(256);
        for (i in [0, 7, 31]) {
            short.set(i);
            long.set(i);
        }
        check(short.equals(long), "same logical bits");
        check(short.hashCode() == long.hashCode(), "equal sets must hash identically across capacity");
        long.set(150);
        check(!short.equals(long), "additional bit changes logical set");
        check(long.containsAll(short), "superset");
        check(!short.containsAll(long), "strict superset direction");
        check(long.intersects(short), "intersection");
        long.clear(150);
        check(short.hashCode() == long.hashCode(), "cleared tail must not affect hash");
        var copied = short.clone();
        check(copied.equals(short) && copied.hashCode() == short.hashCode(), "clone agrees");
        copied.clear(7);
        check(short.get(7) && !copied.get(7), "clone independent");
        check(short.countSetBits() == 3, "population count including high bit");
        short.reset();
        long.reset();
        check(short.equals(long) && short.hashCode() == long.hashCode(), "empty sets independent of capacity");
        var negativeGet = false;
        try { negativeGet = !short.get(-1); } catch (e:Dynamic) {}
        check(negativeGet, "negative index query must be absent");
        var negativeClear = false;
        try { short.clear(-1); negativeClear = true; } catch (e:Dynamic) {}
        check(negativeClear, "negative index clear must be a no-op");

        var observed = new BitSet(2);
        var oracle = new Map<Int,Bool>();
        for (i in 0...2048) {
            var index = (i * 7919) % 513;
            if (i % 11 == 0) { observed.reset(); oracle.clear(); }
            else if (i % 3 == 0) { observed.clear(index); oracle.remove(index); }
            else { observed.set(index); observed.set(index); oracle.set(index,true); }
            var expected = 0;
            for (k in oracle.keys()) expected++;
            check(observed.countSetBits() == expected, "cardinality after mutation " + i);
            if (i % 31 == 0) {
                var snapshot = observed.clone();
                check(snapshot.countSetBits() == expected, "clone cardinality");
                snapshot.reset();
                check(observed.countSetBits() == expected, "clone reset independence");
            }
        }

        Sys.println("Haxe symbolic bitset checks passed");
    }
}
