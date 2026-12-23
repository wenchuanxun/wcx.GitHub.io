# detect local AI dev environment on Windows (AMD APU / iGPU)
# usage: powershell -ExecutionPolicy Bypass -File scripts\check_env.ps1

Write-Host "=== AMD AI dev environment check ===" -ForegroundColor Cyan

# --- CPU ---
$cpu = Get-CimInstance Win32_Processor
Write-Host "`n[CPU]" -ForegroundColor Yellow
Write-Host ("  {0}  ({1} cores / {2} threads)" -f $cpu.Name.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors)

# --- RAM ---
$ramGB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
$sticks = @(Get-CimInstance Win32_PhysicalMemory)
Write-Host "`n[RAM]" -ForegroundColor Yellow
Write-Host ("  total: {0} GB  ({1} module(s), speed {2} MT/s)" -f $ramGB, $sticks.Count, ($sticks | Select-Object -First 1).ConfiguredClockSpeed)
if ($sticks.Count -lt 2) {
    Write-Host "  WARNING: single-channel memory. LLM speed will suffer badly. Add a second stick." -ForegroundColor Red
} else {
    Write-Host "  multi-channel: OK" -ForegroundColor Green
}

# --- GPU / display adapters ---
Write-Host "`n[GPU / display adapters]" -ForegroundColor Yellow
Get-CimInstance Win32_VideoController | ForEach-Object {
    $vramMB = [math]::Round($_.AdapterRAM / 1MB, 0)
    Write-Host ("  {0}  driver {1}" -f $_.Name, $_.DriverVersion)
    # AdapterRAM overflows for >4GB devices; treat 4095MB as unreliable
    if ($vramMB -gt 0 -and $vramMB -lt 4095) { Write-Host ("    reported dedicated VRAM: ~{0} MB" -f $vramMB) }
}

# --- NPU (XDNA) detection via PnP devices ---
Write-Host "`n[NPU]" -ForegroundColor Yellow
$npu = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object {
    $_.FriendlyName -match "NPU|compute accelerator"
}
if ($npu) {
    $npu | ForEach-Object { Write-Host ("  found: {0} ({1})" -f $_.FriendlyName, $_.Status) }
} else {
    Write-Host "  not detected (fine - this repo mainly uses the iGPU)"
}

# --- page file ---
Write-Host "`n[Page file]" -ForegroundColor Yellow
Get-CimInstance Win32_PageFileUsage | ForEach-Object {
    Write-Host ("  {0}: {1} MB allocated, {2} MB peak used" -f $_.Name, $_.AllocatedBaseSize, $_.PeakUsage)
}

# --- tools availability ---
Write-Host "`n[Tools]" -ForegroundColor Yellow
foreach ($tool in "ollama", "python", "git", "winget") {
    $cmd = Get-Command $tool -ErrorAction SilentlyContinue
    if ($cmd) { Write-Host ("  {0}: {1}" -f $tool, $cmd.Source) -ForegroundColor Green }
    else { Write-Host ("  {0}: not installed" -f $tool) -ForegroundColor DarkGray }
}

Write-Host "`nDone. See docs/01-apu-windows-setup.md for what to fix." -ForegroundColor Cyan
