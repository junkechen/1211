# WorkBuddy Workspace Monitor & Backup

A WorkBuddy skill (plugin) that monitors workspace changes and automatically backs up files to prevent data loss.

## Features

- Monitors WorkBuddy workspace directories
- Detects new, modified, and deleted files
- Incremental backup (only changed files)
- Windows Task Scheduler integration for automatic periodic backups
- Operation logging

## Installation

### Method 1: Install from GitHub

1. Clone this repository or download the ZIP:
   ```bash
   git clone https://github.com/YOUR_USERNAME/workbuddy-workspace-monitor-backup.git
   ```

2. Copy to WorkBuddy plugins directory:
   ```bash
   # For current user
   cp -r workbuddy-workspace-monitor-backup ~/.workbuddy/plugins/marketplaces/codebuddy-plugins-official/plugins/workspace-monitor-backup
   
   # Or for all users (requires admin)
   cp -r workbuddy-workspace-monitor-backup "C:\ProgramData\.workbuddy\plugins\marketplaces\codebuddy-plugins-official\plugins\workspace-monitor-backup"
   ```

3. Enable the plugin in `settings.json`:
   ```json
   {
     "enabledPlugins": {
       "workspace-monitor-backup@codebuddy-plugins-official": true
     }
   }
   ```

4. Restart WorkBuddy

### Method 2: Manual Installation

1. Copy `backup-workspace.ps1` and `scheduled-backup.ps1` to your workspace
2. Run the scripts as needed

## Usage

### Option A: Set Up Scheduled Task (Recommended)

```powershell
# Install scheduled task (runs every 30 minutes)
.\scheduled-backup.ps1 -Action install

# Uninstall scheduled task
.\scheduled-backup.ps1 -Action uninstall

# Manual backup
.\scheduled-backup.ps1 -Action backup
```

### Option B: Manual Execution

```powershell
# One-time backup
.\backup-workspace.ps1 -OneTime

# Continuous monitoring (check every 60 seconds)
.\backup-workspace.ps1 -IntervalSeconds 60

# Custom paths
.\backup-workspace.ps1 -WatchPath "C:\Your\Custom\Path" -BackupRoot "C:\Your\Backup\Path" -OneTime
```

## Configuration

| Parameter | Default | Description |
|-----------|---------|-------------|
| `-WatchPath` | `C:\Users\Administrator\WorkBuddy` | Workspace to monitor |
| `-BackupRoot` | `<WatchPath>\Backups` | Backup destination |
| `-IntervalSeconds` | 60 | Check interval (continuous mode) |
| `-IntervalMinutes` | 30 | Backup interval (scheduled task) |

## Backup Directory Structure

```
<Workspace>\
├── backup-workspace.ps1
├── scheduled-backup.ps1
└── Backups\
    ├── backup.log
    ├── snapshots\
    │   ├── <workspace-id>.json
    │   └── ...
    └── <timestamp>\
        ├── <workspace>\
        │   ├── added\
        │   ├── modified\
        │   └── deleted_files.txt
```

## Available Commands

```powershell
# Check scheduled task status
Get-ScheduledTask -TaskName 'WorkBuddy_AutoBackup'

# Run backup now
Start-ScheduledTask -TaskName 'WorkBuddy_AutoBackup'

# View backup logs
Get-Content 'C:\Users\Administrator\WorkBuddy\Backups\backup.log'
```

## Recovery

When workspace is lost:
1. Check `Backups/` directory for recent backup timestamps
2. Navigate to the latest backup folder
3. Copy files from `added/` and `modified/` subdirectories
4. Check `deleted_files.txt` for previously deleted files

## Requirements

- Windows PowerShell 5.1+
- Administrator privileges (for scheduled task installation)

## License

MIT License

## Author

WorkBuddy User
