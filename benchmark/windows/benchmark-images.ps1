param(
    [Parameter(Mandatory = $true)]
    [string]$InputDirectory,

    [Parameter(Mandatory = $true)]
    [string]$TesseractPath,

    [Parameter(Mandatory = $true)]
    [string]$OutputDirectory,

    [string]$Language = "ron",
    [ValidateRange(0, 3)]
    [int]$Oem = 1,
    [ValidateRange(0, 13)]
    [int]$Psm = 3,
    [string]$CsvPath = "",
    [string]$TessdataDirectory = "",
    [ValidateRange(1, 64)]
    [int]$ThreadLimit = 1
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $InputDirectory -PathType Container)) {
    throw "Input directory not found: $InputDirectory"
}
if (-not (Test-Path -LiteralPath $TesseractPath -PathType Leaf)) {
    throw "Tesseract executable not found: $TesseractPath"
}

New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
if (-not $CsvPath) {
    $CsvPath = Join-Path $OutputDirectory "benchmark-results.csv"
}

$extensions = @(".png", ".jpg", ".jpeg", ".tif", ".tiff", ".bmp", ".pnm", ".webp")
$files = Get-ChildItem -LiteralPath $InputDirectory -File |
    Where-Object { $extensions -contains $_.Extension.ToLowerInvariant() } |
    Sort-Object Name

if ($files.Count -eq 0) {
    throw "No supported image files found in $InputDirectory"
}

$oldThreadLimit = $env:OMP_THREAD_LIMIT
$oldTessdataPrefix = $env:TESSDATA_PREFIX
$results = [System.Collections.Generic.List[object]]::new()

try {
    if ($TessdataDirectory) {
        if (-not (Test-Path -LiteralPath $TessdataDirectory -PathType Container)) {
            throw "Tessdata directory not found: $TessdataDirectory"
        }
        $env:TESSDATA_PREFIX = $TessdataDirectory
    }

    Write-Host "Tesseract benchmark"
    $env:OMP_THREAD_LIMIT = "$ThreadLimit"
    Write-Host "Language: $Language | OEM: $Oem | PSM: $Psm | OMP thread limit: $ThreadLimit"
    Write-Host "Images: $($files.Count)"
    Write-Host "Output: $OutputDirectory"

    foreach ($file in $files) {
        $baseName = [IO.Path]::GetFileNameWithoutExtension($file.Name)
        $outputBase = Join-Path $OutputDirectory $baseName
        $stopwatch = [Diagnostics.Stopwatch]::StartNew()
        $log = & $TesseractPath $file.FullName $outputBase -l $Language --oem $Oem --psm $Psm 2>&1
        $exitCode = $LASTEXITCODE
        $stopwatch.Stop()

        $textPath = "$outputBase.txt"
        $textBytes = 0
        if (Test-Path -LiteralPath $textPath -PathType Leaf) {
            $textBytes = (Get-Item -LiteralPath $textPath).Length
        }

        $status = if ($exitCode -eq 0 -and $textBytes -gt 0) { "OK" } else { "ERROR" }
        $results.Add([pscustomobject]@{
            File = $file.Name
            Status = $status
            ExitCode = $exitCode
            Seconds = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 3)
            OutputBytes = $textBytes
            InputBytes = $file.Length
        })

        Write-Host ("[{0}] {1} - {2:N3}s, output {3} bytes" -f $status, $file.Name, $stopwatch.Elapsed.TotalSeconds, $textBytes)
        if ($status -eq "ERROR" -and $log) {
            $log | ForEach-Object { Write-Host $_ }
        }
    }
}
finally {
    $env:OMP_THREAD_LIMIT = $oldThreadLimit
    $env:TESSDATA_PREFIX = $oldTessdataPrefix
}

$results | Export-Csv -LiteralPath $CsvPath -NoTypeInformation -Encoding UTF8
$successful = @($results | Where-Object Status -eq "OK")
$totalSeconds = ($results | Measure-Object -Property Seconds -Sum).Sum
$pagesPerMinute = if ($totalSeconds -gt 0) {
    [Math]::Round(($successful.Count / $totalSeconds) * 60, 2)
} else {
    0
}

Write-Host ""
Write-Host "Completed: $($successful.Count)/$($results.Count) images"
Write-Host "Total OCR time: $([Math]::Round($totalSeconds, 2)) seconds"
Write-Host "Throughput: $pagesPerMinute images/minute"
Write-Host "CSV: $CsvPath"

if ($successful.Count -ne $results.Count) {
    exit 1
}
