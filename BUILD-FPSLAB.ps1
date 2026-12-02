
# ==========================================
# FPS LAB UTILITY - EXE BUILDER
# Portable executable generator
# ==========================================

$ErrorActionPreference = "Stop"

$Folder = $PSScriptRoot
$Source = Join-Path $Folder "FPSLAB-Utility.ps1"
$Output = Join-Path $Folder "FPSLAB-Utility.exe"

Write-Host ""
Write-Host "==================================" -ForegroundColor Cyan
Write-Host "       FPS LAB EXE BUILDER"
Write-Host "==================================" -ForegroundColor Cyan
Write-Host ""

# Check source
if (!(Test-Path $Source)) {
    Write-Host "ERRO: FPSLAB-Utility.ps1 nao encontrado!" -ForegroundColor Red
    Read-Host "Pressione ENTER para sair"
    exit
}

# Install PS2EXE if needed
if (!(Get-Module -ListAvailable -Name ps2exe)) {
    Write-Host "Instalando compilador PS2EXE..." -ForegroundColor Yellow

    Install-Module ps2exe -Scope CurrentUser -Force
}

Import-Module ps2exe -Force

# Compile
Write-Host "Compilando FPS Lab Utility..." -ForegroundColor Cyan

Invoke-PS2EXE `
    -InputFile $Source `
    -OutputFile $Output `
    -NoConsole `
    -RequireAdmin

if (Test-Path $Output) {
    Write-Host ""
    Write-Host "SUCESSO! EXE CRIADO!" -ForegroundColor Green
    Write-Host "Arquivo: $Output" -ForegroundColor Green
} else {
    Write-Host "Falha ao criar o EXE." -ForegroundColor Red
}

Write-Host ""
Read-Host "Pressione ENTER para fechar"
