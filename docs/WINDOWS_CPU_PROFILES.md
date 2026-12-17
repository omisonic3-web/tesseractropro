# Windows x64 CPU profiles for TesseractRO Pro

This guide separates a redistributable Windows build from a machine-specific
benchmark build. The default CMake configuration is the compatibility profile:
`ENABLE_NATIVE=OFF` leaves the generic code path available, while Tesseract's
architecture detector selects an optimized implementation only when the
running CPU reports the required instruction-set support.

## 1. Redistributable profile (recommended)

Use this profile for the Windows installer or ZIP distributed to other PCs:

```powershell
cmake -S . -B build/win64-release -A x64 -DCMAKE_BUILD_TYPE=Release -DFAST_FLOAT=ON -DENABLE_NATIVE=OFF -DBUILD_TESTS=ON
cmake --build build/win64-release --config Release --parallel
ctest --test-dir build/win64-release -C Release --output-on-failure
```

Do not add global `/arch:AVX2`, `/arch:AVX512`, or equivalent whole-target
flags to this profile. Architecture-specific translation units are compiled
with their own flags and selected through runtime CPU detection. This avoids
making the entire executable require the build machine's instruction set.

## 2. Local performance profile

For a benchmark performed only on the current PC, use a separate build
directory and record the compiler, CPU, CMake options, and commit SHA:

```powershell
cmake -S . -B build/win64-benchmark -A x64 -DCMAKE_BUILD_TYPE=Release -DFAST_FLOAT=ON -DENABLE_NATIVE=OFF -DBUILD_TESTS=ON
cmake --build build/win64-benchmark --config Release --parallel
```

The current MSVC configuration enables architecture-specific AVX/AVX2 and
other supported source files separately. Keep `ENABLE_NATIVE=OFF` unless a
compiler/toolchain-specific test proves that enabling it is supported and
does not make the resulting package machine-dependent.

## 3. Benchmark protocol

1. Use the same image corpus, `ron.traineddata`, OEM, PSM, DPI, and output
   settings for every run.
2. Run the Windows image benchmark at thread limits 1, 2, and 4 when supported.
3. Perform at least three runs per setting and compare median elapsed time,
   not the fastest run.
4. Review the actual text for Romanian diacritics and recognition errors.
   A faster run is not an improvement if recognition quality regresses.
5. Keep PDF rasterization time separate from OCR time. The image benchmark
   starts with rasterized images and does not measure PDF conversion.
6. For large PDFs, also record total pages, successful/failed pages, peak
   working-set memory, and whether output was complete.

## 4. Acceptance criteria

A performance change is accepted only when:
- the Windows x64 build and relevant tests pass;
- the same Romanian corpus has no unexplained recognition regression;
- the measured speed or memory improvement is repeatable;
- the default distributable build still runs on CPUs without the optional
  instruction set used by an optimized code path.

No speedup is claimed by this document. It defines repeatable build and
measurement profiles; actual results must be collected on the target PC.
