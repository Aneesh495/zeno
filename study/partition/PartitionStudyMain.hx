import haxe.Json;
import PartitionCertificate.PartitionWitness;

/** Small offline interface to the isolated abstract mathematics. */
class PartitionStudyMain {
    static function parseIntField(text:String):Int {
        if (!~/^(0|[1-9][0-9]{0,5})$/.match(text)) throw "expected bounded decimal integer";
        return Std.parseInt(text);
    }

    static function decode(text:String):PartitionWitness {
        if (text.length>4096) throw "witness size bound";
        var obj:Dynamic=Json.parse(text);
        var keys=["a","b","meet","join","rankA","rankB","ordinalA","ordinalB","comparable","mobius","chains"];
        if (obj==null || Reflect.fields(obj).length!=keys.length) throw "expected complete witness";
        for (key in keys) if (!Reflect.hasField(obj,key)) throw "missing field";
        for (key in ["a","b","meet","join"]) {
            var values:Dynamic=Reflect.field(obj,key);
            if (!Std.isOfType(values,Array)) throw "expected label array";
            var arr:Array<Dynamic>=cast values;
            if (arr.length>PartitionCertificate.MAX_CERT_LABELS) throw "label count bound";
            for (value in arr) if (!Std.isOfType(value,Int)) throw "expected integer label";
        }
        for (key in ["rankA","rankB","ordinalA","ordinalB","mobius"])
            if (!Std.isOfType(Reflect.field(obj,key),Int)) throw "expected integer field";
        if (!Std.isOfType(Reflect.field(obj,"comparable"),Bool) ||
            !Std.isOfType(Reflect.field(obj,"chains"),String)) throw "invalid witness field";
        return cast obj;
    }

    public static function main():Void {
        var args=Sys.args();
        try {
            if (args.length==4 && args[0]=="prove") {
                var n=parseIntField(args[1]);
                if (n>PartitionCertificate.MAX_CERT_LABELS) throw "certificate size bound";
                var a=PartitionLattice.fromOrdinal(n,parseIntField(args[2]));
                var b=PartitionLattice.fromOrdinal(n,parseIntField(args[3]));
                Sys.println(Json.stringify(PartitionCertificate.build(a,b)));
            } else if (args.length==2 && args[0]=="verify") {
                if (!PartitionCertificate.verify(decode(args[1]))) throw "witness rejected";
                Sys.println("verified finite partition witness");
            } else if (args.length==2 && args[0]=="count") {
                Sys.println(PartitionLattice.count(parseIntField(args[1])));
            } else {
                throw "usage: prove n ordinalA ordinalB | verify witness-json | count n";
            }
        } catch (e:Dynamic) {
            Sys.stderr().writeString(Std.string(e)+"\n");
            Sys.exit(1);
        }
    }
}
