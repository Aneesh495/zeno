import zeno.core.BitSet;

@:access(zeno.core.BitSet)
class BitSetProof {
    static function check(value:Bool, label:String):Void {
        if (!value) throw label;
    }

    static function scanCount(value:BitSet):Int {
        var result = 0;
        for (i in 0...value.words.length) result += BitSet.popcount32(value.words[i]);
        return result;
    }

    static function countExperiment(label:String, value:BitSet, repeats:Int):Void {
        var scan = 0;
        var cached = 0;
        var start = haxe.Timer.stamp();
        for (i in 0...repeats) scan += scanCount(value);
        var scanMs = (haxe.Timer.stamp() - start) * 1000.0;
        start = haxe.Timer.stamp();
        for (i in 0...repeats) cached += value.countSetBits();
        var cacheMs = (haxe.Timer.stamp() - start) * 1000.0;
        check(scan == cached, "count experiment " + label);
        Sys.println(label + " scan word visits=" + (value.words.length*repeats) +
            " cached word visits=0 scan_ms=" + scanMs + " cached_ms=" + cacheMs);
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

        var wide = new BitSet(262144);
        for (i in 0...256) wide.set(i*997);
        countExperiment("wide sparse",wide,256);
        var tiny = new BitSet(32);
        tiny.set(31);
        countExperiment("tiny control",tiny,256);
        Sys.println("Haxe symbolic bitset checks passed");
    }
}
