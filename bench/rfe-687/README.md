# RFE #687: the CRC-32 of a file, measured

Test code for the discussion of RFE #687 (CRC-32 in ooRexx) on oorexx-devel,
December 2026: is a Rexx CHARIN loop over a native `String~crc32`-like
routine much slower than one call to C for the whole file, or than spawning
a crc32 utility?

- `crc32test.cpp`: a native-API package with `SysCrc32(string [, crc])`
  (byte-at-a-time table), `SysCrc32Z` (zlib's crc32), `SysCrc32File(name
  [, chunk])` and `SysCrc32FileZ` (the whole file in C, one call).
- `crc32tool.c`: a crc32 utility; `gen.c`: test data.
- `bench.rex`, `many.rex`, `purecrc.rex`, `check.rex`: the measurements.
- Windows: `.github/workflows/crc-bench.yml`.

Not a proposal for ooRexx's own implementation.
