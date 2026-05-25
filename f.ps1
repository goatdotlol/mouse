Write-Host "Step 1: Enabling all disabled PnP devices..." -ForegroundColor Cyan
Get-PnpDevice -Status Disabled | Enable-PnpDevice -Confirm:$false -ErrorAction SilentlyContinue

Write-Host "Step 2: Targeting mouse class specifically..." -ForegroundColor Cyan
Get-PnpDevice | Where-Object {$_.Service -eq "mouhid" -or $_.FriendlyName -like "*mouse*" -or $_.Class -eq "Mouse"} | Enable-PnpDevice -Confirm:$false -ErrorAction SilentlyContinue

Write-Host "Step 3: pnputil enable all..." -ForegroundColor Cyan
pnputil /enable-device * 2>$null

Write-Host "Step 4: Scanning for hardware changes..." -ForegroundColor Cyan
pnputil /scan-devices

Write-Host "Step 5: Registry flag reset..." -ForegroundColor Cyan
$paths = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Enum\HID" -Recurse -ErrorAction SilentlyContinue
foreach ($p in $paths) {
    $cf = (Get-ItemProperty -Path $p.PSPath -ErrorAction SilentlyContinue).ConfigFlags
    if ($cf -eq 1) {
        Set-ItemProperty -Path $p.PSPath -Name ConfigFlags -Value 0 -ErrorAction SilentlyContinue
    }
}

Write-Host "Step 6: Restarting mouhid service..." -ForegroundColor Cyan
sc.exe config mouhid start= demand 2>$null
net start mouhid 2>$null

Write-Host "Step 7: Removing and rescanning mouse devices..." -ForegroundColor Cyan
foreach ($dev in (Get-PnpDevice | Where-Object {$_.Service -eq "mouhid" -or $_.Class -eq "Mouse"})) {
    pnputil /remove-device $dev.InstanceId /force 2>$null
}
pnputil /scan-devices

Write-Host "Done. Try moving mouse now. If still dead, restart PC." -ForegroundColor Green
pause
