# Windows x64 CPU profiles for TesseractRO Pro

This guide separates a redistributable Windows build from a machine-specific
benchmark build. The default CMake configuration is the compatibility profile:
`ENABLE_NATIVE=OFF` leaves the generic code path available, while Tesseract's
architecture detector selects an optimized implementation only when the
running CPU reports the required instruction-set support.

## 1. Redistributable profile (recommended)

Use this profile for the Windows installer or ZIP distributed to other PCs:

```powershell
cmake -S . -B build/win64-release -A x64 -DCMAKE_BUILD_TYPE=Release -DFAST_FLOAT=ON -DENABLE_NATIVE=OFF -DOPENMP_BUILD=OFF -DBUILD_TESTS=ON
cmake --build build/win64-release --config Release --parallel
ctest --test-dir build/win64-release -C Release --output-on-failure
```

Do not add global `/arch:AVX2`, `/arch:AVX512`, or equivalent whole-target
flags to this profile. Architecture-specific translation units are compiled
with their own flags and selected through runtime CPU detection. This avoids
making the entire executable require the build machine's instruction set.

## 2. Local performance profile (OpenMP comparison)

The current source has OpenMP parallel loops in the LSTM fully-connected
layers. However, CMake defines `OPENMP_BUILD=OFF` by default, and the layer
uses one thread when the binary is built without OpenMP. In that case,
changing `OMP_THREAD_LIMIT` in the benchmark script cannot make those loops
parallel.

Build a second binary in a separate directory to measure whether OpenMP helps
on the target PC:

```powershell
cmake -S . -B build/win64-openmp -A x64 -DCMAKE_BUILD_TYPE=Release -DFAST_FLOAT=ON -DENABLE_NATIVE=OFF -DOPENMP_BUILD=ON -DBUILD_TESTS=ON
cmake --build build/win64-openmp --config Release --parallel
ctest --test-dir build/win64-openmp -C Release --output-on-failure
```

Confirm in the CMake configure output that OpenMP was found and enabled. If it
was not found, treat this as a serial build and do not interpret thread-limit
results as a parallel comparison. Run the same Romanian image corpus against
both binaries with identical model, OEM, PSM, DPI, and output settings. For
the OpenMP binary, compare thread limits 1, 2, and 4, with at least three runs
per setting and median elapsed time. Also record peak working-set memory and
review output text for recognition changes.

The OpenMP build is an experimental performance profile, not automatically
the redistributable default. Check its runtime-library requirements and test
the resulting package on a clean Windows machine before distribution. Keep
the serial profile available as a fallback.

## 3. CPU-specific build flags

The current MSVC configuration enables architecture-specific AVX/AVX2 and
other supported source files separately. Keep `ENABLE_NATIVE=OFF` unless a
compiler/toolchain-specific test proves that enabling it is supported and
does not make the resulting package machine-dependent.

## 4. Benchmark protocol

1. Use the same image corpus, `ron.traineddata`, OEM, PSM, DPI, and output
   settings for every run.
2. Do not compare a serial binary with an OpenMP binary without recording
   which build was used and confirming OpenMP was actually enabled.
3. Perform at least three runs per setting and compare median elapsed time,
   not the fastest run.
4. Review the actual text for Romanian diacritics and recognition errors.
   A faster run is not an improvement if recognition quality regresses.
5. Keep PDF rasterization time separate from OCR time. The image benchmark
   starts with rasterized images and does not measure PDF conversion.
6. For large PDFs, also record total pages, successful/failed pages, peak
   working-set memory, and whether output was complete.

## 5. Acceptance criteria

A performance change is accepted only when:
- the Windows x64 build and relevant tests pass;
- the same Romanian corpus has no unexplained recognition regression;
- the measured speed or memory improvement is repeatable;
- the default distributable build still runs on CPUs without the optional
  instruction set used by an optimized code path.

No speedup is claimed by this document. It defines repeatable build and
measurement profiles; actual results must be collected on the target PC.
