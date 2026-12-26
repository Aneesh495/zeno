import zeno.core.BitSet;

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
        Sys.println("Haxe symbolic bitset checks passed");
    }
}
