
# ============================================================
# FPS LAB UTILITY
# Windows Gaming Optimization Tool
# Version 1.0
# ============================================================

#Requires -Version 5.1

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = "SilentlyContinue"

# Admin check
$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent()
)

if (-not $principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)) {
    $scriptPath = $PSCommandPath
    Start-Process powershell.exe -Verb RunAs -ArgumentList @(
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-File", "`"$scriptPath`""
    )
    exit
}

# Paths
$DataDir = Join-Path $env:LOCALAPPDATA "FPSLab"
$BackupFile = Join-Path $DataDir "backup.json"

New-Item -ItemType Directory -Path $DataDir -Force | Out-Null

# Window
$form = New-Object System.Windows.Forms.Form
$form.Text = "FPS LAB UTILITY"
$form.Size = New-Object Drawing.Size(850, 650)
$form.StartPosition = "CenterScreen"
$form.BackColor = [Drawing.Color]::FromArgb(15, 20, 32)
$form.ForeColor = [Drawing.Color]::White
$form.FormBorderStyle = "FixedSingle"
$form.MaximizeBox = $false

# Header
$header = New-Object System.Windows.Forms.Label
$header.Text = "FPS LAB UTILITY"
$header.Font = New-Object Drawing.Font("Segoe UI", 24, [Drawing.FontStyle]::Bold)
$header.ForeColor = [Drawing.Color]::FromArgb(0, 220, 255)
$header.Location = New-Object Drawing.Point(25, 15)
$header.Size = New-Object Drawing.Size(500, 45)
$form.Controls.Add($header)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "WINDOWS GAMING OPTIMIZER  |  VERSION 1.0"
$subtitle.Location = New-Object Drawing.Point(30, 62)
$subtitle.Size = New-Object Drawing.Size(500, 25)
$subtitle.ForeColor = [Drawing.Color]::Silver
$form.Controls.Add($subtitle)

# Log
$log = New-Object System.Windows.Forms.TextBox
$log.Location = New-Object Drawing.Point(25, 440)
$log.Size = New-Object Drawing.Size(785, 135)
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = "Vertical"
$log.BackColor = [Drawing.Color]::FromArgb(8, 12, 20)
$log.ForeColor = [Drawing.Color]::FromArgb(0, 220, 180)
$log.Font = New-Object Drawing.Font("Consolas", 9)
$form.Controls.Add($log)

function Write-Log {
    param([string]$Message)
    $log.AppendText("[$(Get-Date -Format 'HH:mm:ss')] $Message`r`n")
}

# Buttons
function New-ActionButton {
    param(
        [string]$Text,
        [int]$X,
        [int]$Y,
        [scriptblock]$Action
    )

    $button = New-Object System.Windows.Forms.Button
    $button.Text = $Text
    $button.Location = New-Object Drawing.Point($X, $Y)
    $button.Size = New-Object Drawing.Size(245, 55)
    $button.FlatStyle = "Flat"
    $button.FlatAppearance.BorderColor = [Drawing.Color]::FromArgb(0, 190, 230)
    $button.BackColor = [Drawing.Color]::FromArgb(27, 39, 57)
    $button.ForeColor = [Drawing.Color]::White
    $button.Font = New-Object Drawing.Font("Segoe UI", 10, [Drawing.FontStyle]::Bold)
    $button.Add_Click($Action)
    $form.Controls.Add($button)
}

function Save-Backup {
    $backup = @{
        Capture = @{}
        PowerPlan = $null
    }

    $capturePaths = @(
        "HKCU:\System\GameConfigStore",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"
    )

    foreach ($path in $capturePaths) {
        $backup.Capture[$path] = @{}

        if (Test-Path $path) {
            $item = Get-ItemProperty -Path $path
            foreach ($name in @(
                "GameDVR_Enabled",
                "GameDVR_FSEBehaviorMode",
                "GameDVR_FSEBehavior"
            )) {
                if ($item.PSObject.Properties.Name -contains $name) {
                    $backup.Capture[$path][$name] = @{
                        Exists = $true
                        Value = $item.$name
                    }
                } else {
                    $backup.Capture[$path][$name] = @{
                        Exists = $false
                    }
                }
            }
        }
    }

    $active = powercfg /getactivescheme
    if ($active -match '([a-fA-F0-9-]{36})') {
        $backup.PowerPlan = $Matches[1]
    }

    $backup | ConvertTo-Json -Depth 8 |
        Set-Content -Path $BackupFile -Encoding UTF8

    Write-Log "Backup salvo em $BackupFile"
}

function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [int]$Value
    )

    if (-not (Test-Path $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    New-ItemProperty -Path $Path -Name $Name `
        -PropertyType DWord -Value $Value -Force | Out-Null
}

function Apply-Gaming {
    Save-Backup

    Write-Log "Aplicando ajustes de jogos..."

    # Disable Windows Game DVR background recording
    Set-RegistryValue `
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR" `
        "AppCaptureEnabled" 0

    Set-RegistryValue `
        "HKCU:\System\GameConfigStore" `
        "GameDVR_Enabled" 0

    # Windows Game Mode ON
    Set-RegistryValue `
        "HKCU:\Software\Microsoft\GameBar" `
        "AutoGameModeEnabled" 1

    Set-RegistryValue `
        "HKCU:\Software\Microsoft\GameBar" `
        "AllowAutoGameMode" 1

    Write-Log "Ajustes de jogos aplicados."
    Write-Log "Reinicie o Windows para garantir a aplicação."
}

function Apply-Power {
    Save-Backup

    Write-Log "Verificando plano de energia..."

    $plans = powercfg /list
    $highPerformance = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"

    if ($plans -match [regex]::Escape($highPerformance)) {
        powercfg /setactive $highPerformance
        Write-Log "Plano Alto Desempenho ativado."
    } else {
        Write-Log "Plano Alto Desempenho não disponível."
        Write-Log "Plano atual preservado."
    }
}

function Clean-Temp {
    Write-Log "Limpando arquivos temporários..."

    $folders = @(
        $env:TEMP,
        "$env:WINDIR\Temp"
    )

    foreach ($folder in $folders) {
        if (Test-Path $folder) {
            Get-ChildItem -Path $folder -Force |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    Write-Log "Limpeza concluída. Arquivos em uso foram ignorados."
}

function Restore-Settings {
    if (-not (Test-Path $BackupFile)) {
        Write-Log "Nenhum backup encontrado."
        return
    }

    $backup = Get-Content $BackupFile -Raw | ConvertFrom-Json

    foreach ($path in $backup.Capture.PSObject.Properties) {
        $registryPath = $path.Name

        foreach ($property in $path.Value.PSObject.Properties) {
            $name = $property.Name
            $saved = $property.Value

            if ($saved.Exists) {
                if (-not (Test-Path $registryPath)) {
                    New-Item -Path $registryPath -Force | Out-Null
                }

                Set-ItemProperty -Path $registryPath `
                    -Name $name -Value $saved.Value
            } else {
                Remove-ItemProperty -Path $registryPath `
                    -Name $name -ErrorAction SilentlyContinue
            }
        }
    }

    if ($backup.PowerPlan) {
        powercfg /setactive $backup.PowerPlan
    }

    Write-Log "Configurações anteriores restauradas."
}

function Create-RestorePoint {
    Write-Log "Tentando criar ponto de restauração..."

    try {
        Enable-ComputerRestore -Drive "$env:SystemDrive\"
        Checkpoint-Computer `
            -Description "FPS Lab Utility Backup" `
            -RestorePointType "MODIFY_SETTINGS"

        Write-Log "Ponto de restauração criado."
    } catch {
        Write-Log "Não foi possível criar o ponto. Verifique a Proteção do Sistema."
    }
}

# Buttons
New-ActionButton "GAMING OPTIMIZATION" 25 120 {
    Apply-Gaming
}

New-ActionButton "HIGH PERFORMANCE" 290 120 {
    Apply-Power
}

New-ActionButton "CLEAN TEMP FILES" 555 120 {
    Clean-Temp
}

New-ActionButton "RESTORE SETTINGS" 25 195 {
    Restore-Settings
}

New-ActionButton "CREATE RESTORE POINT" 290 195 {
    Create-RestorePoint
}

New-ActionButton "SYSTEM INFORMATION" 555 195 {
    $cpu = Get-CimInstance Win32_Processor |
        Select-Object -First 1 -ExpandProperty Name

    $ram = [math]::Round(
        (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 2
    )

    $gpu = Get-CimInstance Win32_VideoController |
        Select-Object -First 1 -ExpandProperty Name

    Write-Log "CPU: $cpu"
    Write-Log "RAM: $ram GB"
    Write-Log "GPU: $gpu"
}

# Warning
$warning = New-Object System.Windows.Forms.Label
$warning.Text = "DICA: crie um ponto de restauração antes de aplicar ajustes."
$warning.Location = New-Object Drawing.Point(30, 285)
$warning.Size = New-Object Drawing.Size(780, 35)
$warning.ForeColor = [Drawing.Color]::Orange
$warning.Font = New-Object Drawing.Font("Segoe UI", 10)
$form.Controls.Add($warning)

$footer = New-Object System.Windows.Forms.Label
$footer.Text = "FPS LAB  |  Built for gamers"
$footer.Location = New-Object Drawing.Point(30, 390)
$footer.Size = New-Object Drawing.Size(780, 25)
$footer.ForeColor = [Drawing.Color]::Gray
$footer.TextAlign = "MiddleCenter"
$form.Controls.Add($footer)

Write-Log "FPS Lab Utility iniciado."
Write-Log "Execute os ajustes com responsabilidade."

[void]$form.ShowDialog()
