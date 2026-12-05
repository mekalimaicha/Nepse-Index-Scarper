<#
  Renames the index CSV files to the final names (the sector names of the NEPSE listed-securities file).
  Safe to run any number of times, on any folder; it understands BOTH the original names and the interim names:

    Banking.csv / (already) Commercial Banks.csv       -> Commercial Banks.csv
    Dev Bank.csv / Development Bank.csv                -> Development Banks.csv
    Hotel and Tourism.csv / Hotels and Tourism.csv     -> Hotels And Tourism.csv
    Hydropower.csv                                     -> Hydro Power.csv
    Manufacture and Processing.csv /
      Manufacturing and Processing.csv                 -> Manufacturing And Processing.csv
    MicroFinance.csv                                   -> Microfinance.csv
    Trading.csv                                        -> Tradings.csv

  Other files (NEPSE, Finance, Investment, Life Insurance, Mutual Fund, Non Life Insurance, Others, ...) are not touched.
  A file is skipped (with a warning) if both the old and the new name exist as different files.

    .\rename_index_files.ps1 -Folder "F:\MEGA\NEPSE Analysis\NEPSE Index Data"
    .\rename_index_files.ps1 -Folder "<repo>\data\indices" -UseGit      # inside the git repo: records the rename
#>
param(
    [Parameter(Mandatory = $true)][string]$Folder,
    [switch]$UseGit
)

$pairs = @(
    @("Banking.csv",                      "Commercial Banks.csv"),
    @("Dev Bank.csv",                     "Development Banks.csv"),
    @("Development Bank.csv",             "Development Banks.csv"),
    @("Hotel and Tourism.csv",            "Hotels And Tourism.csv"),
    @("Hotels and Tourism.csv",           "Hotels And Tourism.csv"),
    @("Hydropower.csv",                   "Hydro Power.csv"),
    @("Manufacture and Processing.csv",   "Manufacturing And Processing.csv"),
    @("Manufacturing and Processing.csv", "Manufacturing And Processing.csv"),
    @("MicroFinance.csv",                 "Microfinance.csv"),
    @("Trading.csv",                      "Tradings.csv")
)

if (-not (Test-Path -LiteralPath $Folder)) { Write-Host "Folder not found: $Folder" -ForegroundColor Yellow; return }

function Move-One($from, $to) {
    if ($UseGit) { git -C $Folder mv -- $from $to }
    else { Rename-Item -LiteralPath (Join-Path $Folder $from) -NewName $to }
}

$done = @{}
foreach ($pair in $pairs) {
    $old = $pair[0]; $new = $pair[1]
    $names  = @(Get-ChildItem -LiteralPath $Folder -File | ForEach-Object { $_.Name })      # fresh list each time
    $hasOld = @($names | Where-Object { $_ -ceq $old }).Count -gt 0                          # exact-case match (Windows ignores case)
    $hasNew = @($names | Where-Object { $_ -ceq $new }).Count -gt 0
    if (-not $hasOld) {
        if ($hasNew -and -not $done.ContainsKey($new)) { Write-Host "  already correct : $new"; $done[$new] = $true }
        continue
    }
    $caseOnly = ($old -ieq $new)                                                             # e.g. "...and Tourism" -> "...And Tourism"
    if (-not $caseOnly -and (Test-Path -LiteralPath (Join-Path $Folder $new))) {
        Write-Host "  SKIPPED (both exist): $old and $new - check manually" -ForegroundColor Yellow
        continue
    }
    if ($caseOnly) { Move-One $old "$old.renaming"; Move-One "$old.renaming" $new } else { Move-One $old $new }
    Write-Host "  renamed         : $old -> $new" -ForegroundColor Green
    $done[$new] = $true
}
$missing = @("Commercial Banks.csv","Development Banks.csv","Hotels And Tourism.csv","Hydro Power.csv",
             "Manufacturing And Processing.csv","Microfinance.csv","Tradings.csv") |
    Where-Object { $n = $_; @(Get-ChildItem -LiteralPath $Folder -File | Where-Object { $_.Name -ceq $n }).Count -eq 0 }
if ($missing) { Write-Host "  not present in this folder: $($missing -join ', ')" -ForegroundColor Yellow }
