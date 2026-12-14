# disk-health-check

PowerShell script that reports SSD/HDD wear, health, temperature and error counts on Windows.

## Usage

```powershell
powershell -ExecutionPolicy Bypass -File .\disk-health.ps1
```

Run as administrator for complete counters. `WearPercent` is the share of rated life used (0 = new).

Optional: install smartmontools (`winget install smartmontools`) to also see total data written and NVMe "Percentage Used".
