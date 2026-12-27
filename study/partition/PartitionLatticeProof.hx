import haxe.Int64;

/** Independent literal controls for the finite partition lattice. */
class PartitionLatticeProof {
    static function check(ok:Bool, message:String):Void {
        if (!ok) throw message;
    }

    static function literalCanonical(word:Array<Int>):Array<Int> {
        var seen:Array<Int> = [];
        return [for (x in word) {
            if (seen.indexOf(x) == -1) seen.push(x);
            seen.indexOf(x);
        }];
    }

    static function literalPartitions(n:Int):Array<Array<Int>> {
        var unique = new Map<String, Array<Int>>();
        function visit(word:Array<Int>):Void {
            if (word.length == n) {
                var p = literalCanonical(word);
                unique.set(p.join(","), p);
                return;
            }
            for (x in 0...n) {
                word.push(x);
                visit(word);
                word.pop();
            }
        }
        visit([]);
        return [for (p in unique) p];
    }

    static function literalJoin(a:Array<Int>, b:Array<Int>):Array<Int> {
        var n = a.length;
        var connected = [for (i in 0...n) [for (j in 0...n)
            a[i] == a[j] || b[i] == b[j]]];
        for (k in 0...n)
            for (i in 0...n)
                for (j in 0...n)
                    connected[i][j] = connected[i][j] || (connected[i][k] && connected[k][j]);
        var labels = [for (i in 0...n) {
            var representative = i;
            for (j in 0...i) if (connected[i][j] && j < representative) representative = j;
            representative;
        }];
        return literalCanonical(labels);
    }


    static function durfeeLiteralControls():Void {
        var words=0;
        var classes=0;
        var fixed=0;
        for (rows in 0...7) for (columns in 0...7) {
            var bySide=[for (_ in 0...(Std.int(Math.min(rows,columns))+1)) 0];
            function walk(widths:Array<Int>, maximum:Int):Void {
                if (widths.length!=rows) {
                    for (x in 0...(maximum+1)) {
                        widths.push(x);
                        walk(widths,x);
                        widths.pop();
                    }
                    return;
                }
                var side=0;
                var area=0;
                for (i in 0...rows) {
                    if (widths[i]>i) side++;
                    area+=widths[i];
                }
                var expected:Array<Int>=[];
                // Cell-wise independent reflection inside each residual
                // rectangle, not the implementation's row-width formula.
                for (i in 0...rows) {
                    var width=0;
                    for (j in 0...columns) {
                        var present=false;
                        if (i<side && j<side) present=true;
                        else if (i<side)
                            present=columns+side-1-j>=widths[side-1-i];
                        else if (j<side)
                            present=side-1-j>=widths[rows+side-1-i];
                        if (present) width++;
                    }
                    expected.push(width);
                }
                var actual=PartitionLattice.durfeeComplement(widths,columns);
                check(PartitionLattice.same(actual,expected),"literal rectangle cell reflection");
                check(PartitionLattice.same(PartitionLattice.durfeeComplement(actual,columns),widths),"rectangle involution");
                var otherArea=0;
                var otherSide=0;
                for (i in 0...rows) {
                    otherArea+=actual[i];
                    if (actual[i]>i) otherSide++;
                }
                check(otherSide==side && area+otherArea==side*(rows+columns),"conditioned area reversal");
                if (PartitionLattice.same(actual,widths)) {
                    bySide[side]++;
                    fixed++;
                }
                words++;
            }
            walk([],columns);
            for (side in 0...bySide.length) {
                check(bySide[side]==PartitionLattice.durfeeComplementFixedCount(rows,columns,side),"fixed boundary count");
                classes++;
            }
        }
        check(words==3431 && classes==140 && fixed==175,"rectangle literal totals");
        check(PartitionLattice.durfeeComplementFixedCount(20,20,10)==63504,"hard palindrome product");
        var rejected=false;
        try { PartitionLattice.durfeeComplement([1,2],2); } catch (_:Dynamic) { rejected=true; }
        check(rejected,"invalid row widths rejected");
        Sys.println("Durfee complement: 3431 literal rectangle partitions, 140 fixed-point classes, 175 fixed outlines passed");
    }

    public static function main():Void {
        durfeeLiteralControls();
        var populations = 0;
        var pairs = 0;
        var extremalChecks = 0;
        var bell = [1, 1, 2, 5, 15, 52];
        for (n in 0...6) {
            var expected = literalPartitions(n);
            var actual = PartitionLattice.enumerate(n);
            check(expected.length == bell[n] && actual.length == expected.length, "Bell count");
            var keys = new Map<String, Bool>();
            for (p in actual) keys.set(p.join(","), true);
            for (p in expected) check(keys.exists(p.join(",")), "literal partition missing");
            populations += actual.length;
            for (a in actual) for (b in actual) {
                pairs++;
                var m = PartitionLattice.meet(a, b);
                var j = PartitionLattice.join(a, b);
                check(PartitionLattice.same(j, literalJoin(a, b)), "join closure");
                for (u in 0...n) for (v in 0...n)
                    check((m[u] == m[v]) == (a[u] == a[v] && b[u] == b[v]), "meet relation");
                check(PartitionLattice.refines(m,a) && PartitionLattice.refines(m,b), "lower");
                check(PartitionLattice.refines(a,j) && PartitionLattice.refines(b,j), "upper");
                check(PartitionLattice.same(PartitionLattice.meet(a,j),a), "absorption meet");
                check(PartitionLattice.same(PartitionLattice.join(a,m),a), "absorption join");
                check(PartitionLattice.rank(m) <= PartitionLattice.rank(a), "rank");
                check(PartitionLattice.rank(a) <= PartitionLattice.rank(j), "rank");
                if (n <= 4) for (c in actual) {
                    extremalChecks++;
                    if (PartitionLattice.refines(c,a) && PartitionLattice.refines(c,b))
                        check(PartitionLattice.refines(c,m), "greatest lower bound");
                    if (PartitionLattice.refines(a,c) && PartitionLattice.refines(b,c))
                        check(PartitionLattice.refines(j,c), "least upper bound");
                }
            }
        }
        check(populations == 76 && pairs == 2960 && extremalChecks == 3510, "oracle totals");
        check(PartitionLattice.same(PartitionLattice.canonical([9, -2, 9, 5, -2]), [0,1,0,2,1]), "canonical");
        check(PartitionLattice.enumerate(7).length == 877, "hard Bell7");
        for (bad in [[1],[0,2],[0,-1]]) {
            var rejected = false;
            try { PartitionLattice.rank(bad); } catch (_:Dynamic) { rejected = true; }
            check(rejected, "bad canonical input");
        }
        var mismatch = false;
        try { PartitionLattice.join([0],[0,1]); } catch (_:Dynamic) { mismatch = true; }
        check(mismatch, "different universes");

        var comparable = 0;
        var negative = 0;
        var muSum = 0;
        var chainSum = 0;
        for (n in 0...6) {
            var population = literalPartitions(n);
            population.sort(function(a,b) return PartitionLattice.rank(a)-PartitionLattice.rank(b));
            for (a in population) {
                var mu = new Map<String, Int>();
                var chains = new Map<String, Int>();
                for (b in population) {
                    if (!PartitionLattice.refines(a,b)) {
                        check(PartitionLattice.mobius(a,b) == 0, "incomparable incidence");
                        check(Int64.compare(PartitionLattice.saturatedChains(a,b),Int64.ofInt(0))==0,
                            "incomparable chains");
                        continue;
                    }
                    comparable++;
                    var key = b.join(",");
                    var value = 1;
                    var count = 1;
                    if (!PartitionLattice.same(a,b)) {
                        value = 0;
                        count = 0;
                        for (z in population) {
                            var zk = z.join(",");
                            if (zk != key && PartitionLattice.refines(a,z) && PartitionLattice.refines(z,b)) {
                                value -= mu.get(zk);
                                if (PartitionLattice.rank(z)+1 == PartitionLattice.rank(b))
                                    count += chains.get(zk);
                            }
                        }
                    }
                    mu.set(key,value);
                    chains.set(key,count);
                    check(PartitionLattice.mobius(a,b)==value, "incidence recurrence");
                    check(Int64.compare(PartitionLattice.saturatedChains(a,b),Int64.ofInt(count))==0,
                        "saturated chain recurrence");
                    if (value<0) negative++;
                    muSum += value;
                    chainSum += count;
                }
            }
        }
        check(comparable==435 && negative==224 && muSum==6 && chainSum==1186, "interval totals");
        var bottom = [for (i in 0...10) i];
        var top = [for (_ in 0...10) 0];
        check(PartitionLattice.mobius(bottom,top)==-362880, "hard Mobius");
        check(Int64.compare(PartitionLattice.saturatedChains(bottom,top),
            Int64.ofInt(2571912)*Int64.ofInt(1000))==0,"hard 64-bit chains");
        Sys.println("Partition intervals: 435 independent recurrence cases, 224 negative Mobius values, exact 2571912000 hard chains passed");

        var inverses = 0;
        for (n in 0...7) {
            var literal = literalPartitions(n);
            literal.sort(function(a,b) return Reflect.compare(a.join(","),b.join(",")));
            check(PartitionLattice.count(n)==literal.length,"ordinal population");
            for (i in 0...literal.length) {
                check(PartitionLattice.ordinal(literal[i])==i,"literal rank");
                check(PartitionLattice.same(PartitionLattice.fromOrdinal(n,i),literal[i]),"literal unrank");
                inverses++;
            }
        }
        check(inverses==279,"literal ordinal count");
        check(PartitionLattice.count(10)==115975,"Bell10");
        check(PartitionLattice.same(PartitionLattice.fromOrdinal(10,0),[for (_ in 0...10) 0]),"first");
        check(PartitionLattice.same(PartitionLattice.fromOrdinal(10,115974),[for (i in 0...10) i]),"last");
        for (i in [1,7,123,1000,57987,115973])
            check(PartitionLattice.ordinal(PartitionLattice.fromOrdinal(10,i))==i,"hard ordinal inverse");
        var invalidRank = false;
        try { PartitionLattice.fromOrdinal(10,115975); } catch (_:Dynamic) { invalidRank = true; }
        check(invalidRank,"ordinal boundary");
        Sys.println("Partition ordinals: 279 literal rank inverses, Bell10=115975 and hard boundary controls passed");

        var certificates=0;
        for(n in 0...5) {
            var population=literalPartitions(n);
            for(a in population) for(b in population) {
                check(PartitionCertificate.verify(PartitionCertificate.build(a,b)),"detached proof");
                certificates++;
            }
        }
        for(b in literalPartitions(5)) {
            check(PartitionCertificate.verify(PartitionCertificate.build([0,1,2,3,4],b)),"five-label proof");
            certificates++;
        }
        check(certificates==308,"certificate population");
        var attacks=0;
        var c=PartitionCertificate.build([0,1,2],[0,0,0]);
        c.mobius++;
        check(!PartitionCertificate.verify(c),"altered incidence"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.chains="03";
        check(!PartitionCertificate.verify(c),"noncanonical count"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.ordinalB++;
        check(!PartitionCertificate.verify(c),"altered ordinal"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.rankA++;
        check(!PartitionCertificate.verify(c),"altered rank"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.meet=[0,0,0];
        check(!PartitionCertificate.verify(c),"altered meet"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.join=[0,1,2];
        check(!PartitionCertificate.verify(c),"altered join"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.comparable=false;
        check(!PartitionCertificate.verify(c),"altered relation"); attacks++;
        c=PartitionCertificate.build([0,1,2],[0,0,0]); c.a=[1,2,3];
        check(!PartitionCertificate.verify(c),"noncanonical labels"); attacks++;
        check(attacks==8,"altered proof controls");
        Sys.println("Partition certificates: 308 detached replays and 8 altered witnesses passed");
        Sys.println("Partition lattice: 76 literal partitions, 2960 pairs, 3510 extremal controls and Bell7=877 passed");
    }
}
