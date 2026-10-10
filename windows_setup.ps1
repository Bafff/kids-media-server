<#
.SYNOPSIS
Скрипт для развертывания kids-media-server на Windows.
Устанавливает WSL, Docker Desktop, копирует файлы и запускает контейнеры.
#>

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "Скрипт запущен без прав Администратора! Пожалуйста, запустите через run_me.cmd"
    Start-Sleep -Seconds 5
    exit
}

Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " Подготовка kids-media-server на Windows      " -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan

$NeedsReboot = $false

# 1. Установка WSL
Write-Host "`n[1/4] Настройка подсистемы Windows для Linux (WSL)..." -ForegroundColor Yellow
if (-not (Get-Command "wsl" -ErrorAction SilentlyContinue)) {
    Write-Host "Устанавливаем WSL..."
    wsl --install --no-distribution
    $NeedsReboot = $true
} else {
    Write-Host "WSL уже установлен. Выполняем обновление..."
    wsl --update
}

# 2. Установка Docker Desktop
Write-Host "`n[2/4] Проверка Docker Desktop..." -ForegroundColor Yellow
if (-not (Get-Command "docker" -ErrorAction SilentlyContinue)) {
    Write-Host "Docker не найден. Скачиваем Docker Desktop..." -ForegroundColor Cyan
    $installerPath = "$env:TEMP\DockerInstaller.exe"
    Invoke-WebRequest -Uri "https://desktop.docker.com/win/main/amd64/Docker%20Desktop%20Installer.exe" -OutFile $installerPath -UseBasicParsing
    
    Write-Host "Запуск установки Docker Desktop (это займёт пару минут)..." -ForegroundColor Cyan
    Start-Process -FilePath $installerPath -ArgumentList "install", "--quiet", "--accept-license" -Wait
    Write-Host "✅ Docker установлен!" -ForegroundColor Green
    $NeedsReboot = $true
} else {
    Write-Host "✅ Docker уже установлен." -ForegroundColor Green
}

if ($NeedsReboot) {
    Write-Host "`nВНИМАНИЕ: Необходимо ПЕРЕЗАГРУЗИТЬ компьютер, чтобы Docker и WSL запустились корректно." -ForegroundColor Red
    Write-Host "После перезагрузки просто запустите run_me.cmd ещё раз." -ForegroundColor Red
    Read-Host "Нажмите Enter для выхода"
    exit
}

# 3. Копирование файлов
Write-Host "`n[3/4] Копирование файлов из Яндекс.Диска..." -ForegroundColor Yellow
$sourcePath = $PSScriptRoot
$destDir = "C:\Repos\Personal\kids-media-server"

$sourceNormalized = (Resolve-Path $sourcePath).Path.TrimEnd('\')
$destNormalized = (Resolve-Path $destDir -ErrorAction SilentlyContinue).Path
if ($null -ne $destNormalized) { $destNormalized = $destNormalized.TrimEnd('\') }

if ($sourceNormalized -eq $destNormalized) {
    Write-Host "Вы уже запускаете скрипт из целевой папки."
} else {
    if (Test-Path "$destDir\docker-compose.yml") {
        Write-Host "⚠️ ВНИМАНИЕ: Сервер уже существует в $destDir!" -ForegroundColor Red
        Write-Host "Пропуск копирования, чтобы не перезаписать вашу активную базу данных старыми файлами из облака." -ForegroundColor Yellow
    } else {
        if (-not (Test-Path $destDir)) { New-Item -Path $destDir -ItemType Directory -Force | Out-Null }
        Write-Host "Копируем данные из $sourcePath в $destDir ..."
        # Используем robocopy для безопасного копирования со скрытыми файлами без вложенности
        robocopy "$sourcePath" "$destDir" /E /H /NJH /NJS /NDL /NC /NS /R:1 /W:1 | Out-Null
        Write-Host "✅ Файлы успешно скопированы." -ForegroundColor Green
    }
}

# 4. Запуск Docker Compose
Write-Host "`n[4/4] Запуск медиа-сервера..." -ForegroundColor Yellow
Set-Location -Path $destDir

Write-Host "Проверяем Docker..."
$dockerReady = $false
for ($i = 0; $i -lt 5; $i++) {
    docker info 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { $dockerReady = $true; break }
    Start-Sleep -Seconds 2
}

if (-not $dockerReady) {
    Write-Host "Пытаемся запустить Docker Desktop..." -ForegroundColor Cyan
    $dockerExe = "$env:ProgramFiles\Docker\Docker\Docker Desktop.exe"
    if (Test-Path $dockerExe) { Start-Process -FilePath $dockerExe }
    Write-Host "Ждем запуска Docker (до 60 секунд)..."
    for ($i = 0; $i -lt 30; $i++) {
        docker info 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { $dockerReady = $true; break }
        Start-Sleep -Seconds 2
    }
}

if ($dockerReady) {
    Write-Host "Поднимаем контейнеры (docker compose up -d)..." -ForegroundColor Cyan
    docker compose up -d
    if ($LASTEXITCODE -eq 0) {
        Write-Host "`n✅ Всё готово! Ваш медиа-сервер успешно запущен на Windows!" -ForegroundColor Green
        Write-Host "Веб-интерфейс Pinchflat: http://localhost:8945" -ForegroundColor Green
        Write-Host "Веб-интерфейс Jellyfin: http://localhost:8096" -ForegroundColor Green
    } else {
        Write-Host "`n❌ Ошибка при запуске docker compose." -ForegroundColor Red
    }
} else {
    Write-Host "`n❌ Docker всё ещё не запущен." -ForegroundColor Red
    Write-Host "Откройте меню 'Пуск', запустите 'Docker Desktop' вручную и запустите скрипт заново." -ForegroundColor Yellow
}

Write-Host "`nГотово." -ForegroundColor Cyan
Read-Host "Нажмите Enter, чтобы закрыть окно"
