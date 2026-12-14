<#
.SYNOPSIS
  Reports wear, health and write totals for every physical disk on Windows.
.DESCRIPTION
  Uses built-in storage reliability counters. If smartctl (smartmontools) is installed,
  also prints NVMe "Percentage Used" and "Data Units Written" for extra detail.
  Run from an elevated (admin) PowerShell for complete counters.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\disk-health.ps1
#>

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).
  IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
  Write-Warning "Not running as administrator: some counters may be blank."
}

$diskReports = foreach ($physicalDisk in Get-PhysicalDisk) {
  $reliability = $physicalDisk | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
  [PSCustomObject]@{
    Id           = $physicalDisk.DeviceId
    Model        = $physicalDisk.FriendlyName
    Type         = $physicalDisk.MediaType
    Bus          = $physicalDisk.BusType
    SizeGB       = [math]::Round($physicalDisk.Size / 1GB)
    Health       = $physicalDisk.HealthStatus
    WearPercent  = if ($null -ne $reliability.Wear) { $reliability.Wear } else { 'n/a' }
    TempC        = if ($reliability.Temperature) { $reliability.Temperature } else { 'n/a' }
    PowerOnHours = if ($reliability.PowerOnHours) { $reliability.PowerOnHours } else { 'n/a' }
    ReadErrors   = $reliability.ReadErrorsTotal
    WriteErrors  = $reliability.WriteErrorsTotal
  }
}

Write-Host "`n=== Disk health (WearPercent = % of rated life used, 0 = new) ===" -ForegroundColor Cyan
$diskReports | Format-Table -AutoSize

$smartctl = Get-Command smartctl -ErrorAction SilentlyContinue
if (-not $smartctl) {
  Write-Host "Tip: install smartmontools (winget install smartmontools) for total bytes written." -ForegroundColor DarkGray
  return
}

Write-Host "=== smartctl detail ===" -ForegroundColor Cyan
$scanLines = & smartctl --scan
foreach ($scanLine in $scanLines) {
  $devicePath = ($scanLine -split '\s+')[0]
  Write-Host "`n--- $devicePath ---" -ForegroundColor Yellow
  $smartOutput = & smartctl -a $devicePath
  $smartOutput | Select-String -Pattern 'Model Number|Device Model|Percentage Used|Data Units Written|Wear_Leveling|Total_LBAs_Written|Media_Wearout|SMART overall-health' |
    ForEach-Object { $_.Line.Trim() }
}
