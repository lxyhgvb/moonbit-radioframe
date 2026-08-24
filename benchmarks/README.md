# Benchmarks

The benchmark entry points live in `test/benchmark_test.mbt` and use MoonBit's native `@bench.T` runner. Each timed workload has a neighboring ordinary test that checks the result, so a faster run cannot hide an incorrect decode or reassembly.

Run the native release benchmark from the module root:

```text
moon bench --target native --release -p test
```

The checked-in result is a local measurement with the exact toolchain and input sizes recorded. Timing is machine-dependent and is evidence for regression discussion, not a universal performance claim. Re-run the command after changing protocol code and record a new dated result when comparing machines or toolchains.

Current workloads:

- IPv6/UDP decode of a 72-byte UDP datagram.
- IPHC compress/decompress of the same packet with zero traffic fields, fixed test addresses, and compressed UDP ports.
- Reverse-order fragmentation and reassembly of the compressed packet at a 40-byte MTU.
