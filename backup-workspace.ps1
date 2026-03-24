# WorkBuddy Workspace Monitor & Auto Backup Script
# Monitors workspace file changes and automatically backs up new/modified files

param(
    [string]$WatchPath = "C:\Users\Administrator\WorkBuddy",
    [string]$BackupRoot = "C:\Users\Administrator\WorkBuddy\Backups",
    [int]$IntervalSeconds = 60,
    [switch]$OneTime = $false
)

# Configuration
$DateFormat = "yyyy-MM-dd_HH-mm-ss"
$LogFile = Join-Path $BackupRoot "backup.log"

# Ensure backup directory exists
if (-not (Test-Path $BackupRoot)) {
    New-Item -ItemType Directory -Path $BackupRoot -Force | Out-Null
}

# Logging function
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logEntry = "[$timestamp] [$Level] $Message"
    Write-Host $logEntry
    
    # Ensure log directory exists
    $logDir = Split-Path $LogFile -Parent
    if (-not (Test-Path $logDir)) {
        New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    }
    
    Add-Content -Path $LogFile -Value $logEntry -Encoding UTF8
}

# Create file snapshot (records current file state)
function Get-FileSnapshot {
    param([string]$Path)
    
    $snapshot = @{}
    if (Test-Path $Path) {
        Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $key = $_.FullName.Substring($Path.Length + 1)
            $snapshot[$key] = @{
                LastWriteTime = $_.LastWriteTime.ToString("yyyy-MM-ddHHmmss")
                Length = $_.Length
            }
        }
    }
    return $snapshot
}

# Compare snapshot differences
function Compare-Snapshots {
    param(
        [hashtable]$OldSnapshot,
        [hashtable]$NewSnapshot
    )
    
    $changes = @{
        Added = @()
        Modified = @()
        Deleted = @()
    }
    
    # Check for added and modified
    foreach ($key in $NewSnapshot.Keys) {
        if (-not $OldSnapshot.ContainsKey($key)) {
            $changes.Added += $key
        }
        elseif ($OldSnapshot[$key].LastWriteTime -ne $NewSnapshot[$key].LastWriteTime) {
            $changes.Modified += $key
        }
    }
    
    # Check for deleted
    foreach ($key in $OldSnapshot.Keys) {
        if (-not $NewSnapshot.ContainsKey($key)) {
            $changes.Deleted += $key
        }
    }
    
    return $changes
}

# Backup files
function Backup-Files {
    param(
        [string]$SourcePath,
        [string]$BackupPath,
        [string[]]$Files,
        [string]$ChangeType
    )
    
    if ($Files.Count -eq 0) { return }
    
    $backupDir = Join-Path $BackupPath $ChangeType
    if (-not (Test-Path $backupDir)) {
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    }
    
    foreach ($file in $Files) {
        $sourceFile = Join-Path $SourcePath $file
        $relativePath = $file
        
        if (Test-Path $sourceFile) {
            # Maintain directory structure
            $destDir = Split-Path (Join-Path $backupDir $file) -Parent
            if (-not (Test-Path $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            
            Copy-Item -Path $sourceFile -Destination (Join-Path $backupDir $file) -Force
            Write-Log "  [$ChangeType] $relativePath"
        }
    }
}

# Execute backup
function Start-Backup {
    $timestamp = Get-Date -Format $DateFormat
    $backupPath = Join-Path $BackupRoot $timestamp
    
    Write-Log "========== Starting backup: $timestamp =========="
    
    # Create backup for each workspace
    $workspaces = Get-ChildItem -Path $WatchPath -Directory -ErrorAction SilentlyContinue | 
                  Where-Object { $_.Name -match "^\d{14}$" -or $_.Name -eq "Claw" }
    
    foreach ($workspace in $workspaces) {
        Write-Log "Checking workspace: $($workspace.Name)"
        
        # Get current snapshot
        $currentSnapshot = Get-FileSnapshot -Path $workspace.FullName
        
        # Check for previous state
        $snapshotFile = Join-Path $BackupRoot "snapshots\$($workspace.Name).json"
        
        if (Test-Path $snapshotFile) {
            $oldSnapshot = @{}
            try {
                $json = Get-Content $snapshotFile -Raw -Encoding UTF8 | ConvertFrom-Json
                foreach ($prop in $json.PSObject.Properties) {
                    $oldSnapshot[$prop.Name] = $prop.Value
                }
            }
            catch {
                Write-Log "Failed to read snapshot, will create new one" "WARN"
            }
            
            # Compare differences
            $changes = Compare-Snapshots -OldSnapshot $oldSnapshot -NewSnapshot $currentSnapshot
            
            if ($changes.Added.Count -gt 0 -or $changes.Modified.Count -gt 0 -or $changes.Deleted.Count -gt 0) {
                $wsBackupPath = Join-Path $backupPath $workspace.Name
                
                Write-Log "  New files: $($changes.Added.Count)"
                Write-Log "  Modified files: $($changes.Modified.Count)"
                Write-Log "  Deleted files: $($changes.Deleted.Count)"
                
                # Backup added and modified files
                Backup-Files -SourcePath $workspace.FullName -BackupPath $wsBackupPath -Files $changes.Added -ChangeType "added"
                Backup-Files -SourcePath $workspace.FullName -BackupPath $wsBackupPath -Files $changes.Modified -ChangeType "modified"
                
                # Record deleted files list
                if ($changes.Deleted.Count -gt 0) {
                    $deletedFile = Join-Path $wsBackupPath "deleted_files.txt"
                    $changes.Deleted | Out-File -FilePath $deletedFile -Encoding UTF8
                }
                
                Write-Log "  Workspace [$($workspace.Name)] backup complete"
            }
            else {
                Write-Log "  Workspace [$($workspace.Name)] no changes"
            }
        }
        
        # Update snapshot
        $snapshotDir = Join-Path $BackupRoot "snapshots"
        if (-not (Test-Path $snapshotDir)) {
            New-Item -ItemType Directory -Path $snapshotDir -Force | Out-Null
        }
        
        $currentSnapshot | ConvertTo-Json -Depth 10 | Set-Content -Path $snapshotFile -Encoding UTF8
    }
    
    Write-Log "========== Backup complete =========="
    Write-Log ""
}

# Main loop
Write-Log "========== WorkBuddy Workspace Monitor Started =========="
Write-Log "Watch path: $WatchPath"
Write-Log "Backup path: $BackupRoot"
Write-Log "Check interval: $IntervalSeconds seconds"
Write-Log ""

if ($OneTime) {
    # Single execution
    Start-Backup
}
else {
    # Continuous monitoring
    Write-Log "Starting continuous monitoring... (Press Ctrl+C to stop)"
    Write-Log ""
    
    while ($true) {
        Start-Backup
        Write-Log "Waiting $IntervalSeconds seconds before next check..."
        Start-Sleep -Seconds $IntervalSeconds
    }
}
