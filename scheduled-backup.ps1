# WorkBuddy Workspace Backup - Scheduled Task Version
# Usage:
#   .\scheduled-backup.ps1 -Action install   # Install scheduled task
#   .\scheduled-backup.ps1 -Action uninstall # Uninstall scheduled task
#   .\scheduled-backup.ps1 -Action backup    # Run backup immediately

param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("install", "uninstall", "backup")]
    [string]$Action,
    
    [string]$WatchPath = "C:\Users\Administrator\WorkBuddy",
    [string]$BackupRoot = "C:\Users\Administrator\WorkBuddy\Backups",
    [int]$IntervalMinutes = 30
)

$ScriptPath = $MyInvocation.MyCommand.Path
$ScriptDir = Split-Path $ScriptPath -Parent

function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    Write-Host $logEntry
}

function Install-ScheduledTask {
    # Create main backup script (if not exists)
    $mainScript = Join-Path $ScriptDir "backup-workspace.ps1"
    if (-not (Test-Path $mainScript)) {
        Write-Log "Error: backup-workspace.ps1 does not exist" "ERROR"
        return
    }
    
    # Create scheduled task
    $taskName = "WorkBuddy_AutoBackup"
    $description = "Auto backup WorkBuddy workspace"
    
    # Check if task already exists
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    
    if ($existingTask) {
        Write-Log "Task already exists, updating..."
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
    }
    
    # Create trigger - execute every N minutes
    $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes $IntervalMinutes) -RepetitionDuration (New-TimeSpan -Days 9999)
    
    # Create action - run PowerShell script
    $action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -WindowStyle Hidden -File `"$mainScript`" -OneTime"
    
    # Create task settings
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable -RunOnlyIfNetworkAvailable:$false -DontStopOnIdleEnd
    
    # Create task principal
    $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType S4U -RunLevel Highest
    
    # Register task
    Register-ScheduledTask -TaskName $taskName -Trigger $trigger -Action $action -Settings $settings -Principal $principal -Description $description | Out-Null
    
    Write-Log "Scheduled task installed successfully!" "SUCCESS"
    Write-Log "Task name: $taskName"
    Write-Log "Interval: Every $IntervalMinutes minutes"
    Write-Log ""
    Write-Log "Available commands:"
    Write-Log "  Check status: Get-ScheduledTask -TaskName '$taskName'"
    Write-Log "  Run now: Start-ScheduledTask -TaskName '$taskName'"
    Write-Log "  View log: Get-Content '$BackupRoot\backup.log'"
}

function Uninstall-ScheduledTask {
    $taskName = "WorkBuddy_AutoBackup"
    
    $existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($existingTask) {
        Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
        Write-Log "Scheduled task uninstalled" "SUCCESS"
    }
    else {
        Write-Log "Scheduled task does not exist" "WARN"
    }
}

function Start-BackupNow {
    # Invoke main backup script
    $mainScript = Join-Path $ScriptDir "backup-workspace.ps1"
    
    if (Test-Path $mainScript) {
        & $mainScript -WatchPath $WatchPath -BackupRoot $BackupRoot -OneTime
    }
    else {
        Write-Log "Error: backup-workspace.ps1 does not exist" "ERROR"
    }
}

# Execute action
switch ($Action) {
    "install"   { Install-ScheduledTask }
    "uninstall" { Uninstall-ScheduledTask }
    "backup"    { Start-BackupNow }
}
