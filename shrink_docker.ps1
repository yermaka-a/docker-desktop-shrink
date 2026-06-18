$dockerProcesses = Get-Process | Where-Object { $_.Name -like "*docker*" }
$dockerWasRunning = [bool]($dockerProcesses)

if ($dockerWasRunning) {
    Write-Output "Detected running docker processes, start closing..."
    
    # 2. Агрессивно завершаем ВСЕ процессы, содержащие в названии "docker" (включая Backend, Sandbox и т.д.)
    Get-Process | Where-Object { $_.Name -like "*docker*" } | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 4
}

# 2. Теперь гарантированно тушим WSL, так как его процессы больше ничего не держит
Write-Output "Stop WSL subsystem..."
wsl --shutdown
Start-Sleep -Seconds 3

# 3. Путь к файлу диска
$vhdxPath = "C:\Users\ermak\AppData\Local\Docker\wsl\disk\docker_data.vhdx"

# 4. Создаем конфигурацию для diskpart
$diskpartScript = @"
SELECT VDISK FILE="$vhdxPath"
COMPACT VDISK
"@


$scriptPath = "$env:TEMP\diskpart_shrink.txt"
$diskpartScript | Out-File -FilePath $scriptPath -Encoding ascii

# 5. Выполняем сжатие диска
Start-Process diskpart -ArgumentList "/s $scriptPath" -NoNewWindow -Wait
Remove-Item $scriptPath

# 6. Перезапускаем Docker Desktop ТОЛЬКО если он был открыт изначально
if ($dockerWasRunning) {
    Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe"
}
