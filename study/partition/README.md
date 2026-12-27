# Finite partition lattice study

This independent Haxe mathematical study works only with finite abstract labels. It is not connected to the simulator, network protocols, physics or gameplay.

A partition is stored as a restricted-growth word: canonical block labels appear in first-occurrence order. Meet intersects equivalence relations; join closes their union transitively. The rank is the number of singleton classes merged. The interval Mobius coefficient factors over coarse blocks, and the saturated-chain count combines local pairwise merges with exact multinomial interleavings. Lexicographic rank and unrank use suffix population counts rather than materializing a population.

The native certificate verifier independently enumerates finite partitions, checks relation closure, and replays the incidence and saturated-chain recurrences. Certificates are bounded to five labels, while rank/count operations support ten and explicit population enumeration seven. Unsupported inputs fail rather than returning an approximate result.

Run with Haxe 4.3.3 or compatible and Python 3 for source packaging:

```sh
haxe -cp . -main PartitionLatticeProof --interp
haxe -cp . --run PartitionStudyMain count 10
proof=$(haxe -cp . --run PartitionStudyMain prove 4 0 14)
haxe -cp . --run PartitionStudyMain verify "$proof"
python3 package.py partition-study.zip
```

The deterministic archive contains these sources only. Extract into an independent directory, run the same native tests and repackage to reproduce its bytes.
