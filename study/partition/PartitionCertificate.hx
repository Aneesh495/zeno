import haxe.Int64;

/** Detached certificate for a bounded finite partition pair. */
typedef PartitionWitness = {
    var a:Array<Int>;
    var b:Array<Int>;
    var meet:Array<Int>;
    var join:Array<Int>;
    var rankA:Int;
    var rankB:Int;
    var ordinalA:Int;
    var ordinalB:Int;
    var comparable:Bool;
    var mobius:Int;
    var chains:String;
}

class PartitionCertificate {
    public static inline var MAX_CERT_LABELS:Int = 5;

    public static function build(a:Array<Int>, b:Array<Int>):PartitionWitness {
        if (a.length > MAX_CERT_LABELS) throw "certificate population bound";
        return {
            a:a.copy(), b:b.copy(),
            meet:PartitionLattice.meet(a,b), join:PartitionLattice.join(a,b),
            rankA:PartitionLattice.rank(a), rankB:PartitionLattice.rank(b),
            ordinalA:PartitionLattice.ordinal(a), ordinalB:PartitionLattice.ordinal(b),
            comparable:PartitionLattice.refines(a,b), mobius:PartitionLattice.mobius(a,b),
            chains:Int64.toStr(PartitionLattice.saturatedChains(a,b))
        };
    }

    static function valid(a:Array<Int>, n:Int):Bool {
        if (a.length != n || n > MAX_CERT_LABELS) return false;
        var next = 0;
        for (x in a) {
            if (x < 0 || x > next) return false;
            if (x == next) next++;
        }
        return true;
    }

    static function same(a:Array<Int>, b:Array<Int>):Bool {
        if (a.length != b.length) return false;
        for (i in 0...a.length) if (a[i] != b[i]) return false;
        return true;
    }

    static function rank(a:Array<Int>):Int {
        var seen:Array<Int> = [];
        for (x in a) if (seen.indexOf(x)<0) seen.push(x);
        return a.length-seen.length;
    }

    static function refines(a:Array<Int>, b:Array<Int>):Bool {
        for (i in 0...a.length) for (j in (i+1)...a.length)
            if (a[i]==a[j] && b[i]!=b[j]) return false;
        return true;
    }

    /** Independent iterative insertion of the newest label into blocks. */
    static function population(n:Int):Array<Array<Int>> {
        var list:Array<Array<Int>> = [[]];
        for (i in 0...n) {
            var next:Array<Array<Int>> = [];
            for (p in list) {
                var existing = p.length-rank(p);
                for (v in 0...(existing+1)) next.push(p.concat([v]));
            }
            list=next;
        }
        return list;
    }

    static function ordinal(p:Array<Int>, all:Array<Array<Int>>):Int {
        for (i in 0...all.length) if (same(p,all[i])) return i;
        return -1;
    }

    /** Detached replay uses relation closure, literal interval recurrence
        and full finite population ordinals, not the builder's formulas. */
    public static function verify(w:PartitionWitness):Bool {
        try {
            var n=w.a.length;
            if (!valid(w.a,n) || !valid(w.b,n) || !valid(w.meet,n) || !valid(w.join,n)) return false;
            var all=population(n);
            if (rank(w.a)!=w.rankA || rank(w.b)!=w.rankB ||
                ordinal(w.a,all)!=w.ordinalA || ordinal(w.b,all)!=w.ordinalB ||
                refines(w.a,w.b)!=w.comparable) return false;
            var closure=[for (i in 0...n) [for (j in 0...n) w.a[i]==w.a[j] || w.b[i]==w.b[j]]];
            for (k in 0...n) for (i in 0...n) for (j in 0...n)
                closure[i][j]=closure[i][j] || (closure[i][k] && closure[k][j]);
            for (i in 0...n) for (j in 0...n) {
                if ((w.meet[i]==w.meet[j]) != (w.a[i]==w.a[j]&&w.b[i]==w.b[j])) return false;
                if ((w.join[i]==w.join[j]) != closure[i][j]) return false;
            }
            if (!w.comparable) return w.mobius==0 && w.chains=="0";
            var interval=all.filter(function(p) return refines(w.a,p) && refines(p,w.b));
            interval.sort(function(a,b) return rank(a)-rank(b));
            var mu=new Map<String,Int>();
            var chains=new Map<String,Int>();
            for (p in interval) {
                var key=p.join(",");
                var value=1;
                var count=1;
                if (!same(p,w.a)) {
                    value=0;
                    count=0;
                    for (z in interval) {
                        var zk=z.join(",");
                        if (zk!=key && refines(z,p)) {
                            value-=mu.get(zk);
                            if (rank(z)+1==rank(p)) count+=chains.get(zk);
                        }
                    }
                }
                mu.set(key,value);
                chains.set(key,count);
            }
            var target=w.b.join(",");
            return mu.get(target)==w.mobius && Std.string(chains.get(target))==w.chains;
        } catch (_:Dynamic) {
            return false;
        }
    }
}
