# Windows OCR benchmark

This script measures Tesseract OCR time on a fixed folder of images and saves one CSV row per image. It is intended for repeatable before/after comparisons while developing the Romania Turbo branch.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7.
- A built Tesseract executable.
- The requested traineddata file, for example `ron.traineddata`.
- A fixed image corpus. Keep the same files and settings between runs.

## Example

```powershell
.\benchmark\windows\benchmark-images.ps1 `
  -InputDirectory .\benchmark-data\romanian `
  -TesseractPath .\build\bin\tesseract.exe `
  -TessdataDirectory .\tessdata `
  -OutputDirectory .\benchmark-results\run-01 `
  -Language ron -Oem 1 -Psm 3 -ThreadLimit 1
```

The script writes OCR text files and `benchmark-results.csv` in the output directory. It reports elapsed OCR time, output size, exit code, and images per minute. `-ThreadLimit` controls `OMP_THREAD_LIMIT`; compare values such as 1, 2, and 4 only when the build has OpenMP support.

## Comparison rules

1. Use the same image corpus, traineddata file, DPI, OEM, PSM, and build configuration.
2. Run each configuration at least three times; compare the median total time.
3. Do not compare different traineddata variants (for example `tessdata_fast` and `tessdata_best`) as if they were identical.
4. Review the OCR text for Romanian diacritics and recognition errors. Output size alone is not a quality metric.
5. Keep rasterization time separate from OCR time. This script benchmarks images after rasterization; it does not benchmark PDF conversion.
6. Close unrelated CPU-heavy applications during measurements.

The script returns a non-zero exit code if any image fails or produces an empty text file.
