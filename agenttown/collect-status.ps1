param(
    [Parameter(Mandatory=$true)][string]$StateDirectory,
    [int]$LoopSeconds = 0,
    [int]$IntervalSeconds = 3
)
# Poll-based status collector for AgentTown wallpaper.
# Reads process/session signals only; never stores prompts, paths or tool output.
# Runs briefly (scheduled every minute with -LoopSeconds, or once with 0) and exits.
$ErrorActionPreference = 'SilentlyContinue'

if (-not [IO.Directory]::Exists($StateDirectory)) { exit 0 }

# Overlap guard: a single instance owns the mutex for its whole lifetime.
$mutex = New-Object System.Threading.Mutex($false, 'AgentTownCollectStatus')
$owned = $false
try { $owned = $mutex.WaitOne(0) } catch { $owned = $false }
if (-not $owned) { exit 0 }

function Get-NewestWrite([string]$root) {
    if (-not [IO.Directory]::Exists($root)) { return $null }
    $newest = $null
    foreach ($f in [IO.Directory]::EnumerateFiles($root, '*', [IO.SearchOption]::AllDirectories)) {
        try { $t = [IO.File]::GetLastWriteTimeUtc($f) } catch { continue }
        if ($null -eq $newest -or $t -gt $newest) { $newest = $t }
    }
    return $newest
}

function Test-Process([string]$name) {
    return $null -ne (Get-Process -Name $name -ErrorAction SilentlyContinue | Select-Object -First 1)
}

function Write-AgentsJson([string]$dir, $sources) {
    $now = [DateTime]::UtcNow
    $payload = @{ version=1; updatedAt=$now.ToString('o'); sources=$sources } | ConvertTo-Json -Compress -Depth 4
    $file = Join-Path $dir 'agents.json'
    $tmp = Join-Path $dir ([Guid]::NewGuid().ToString('N') + '.tmp')
    $bak = $file + '.bak'
    [IO.File]::WriteAllText($tmp, $payload, (New-Object System.Text.UTF8Encoding($false)))
    # File.Replace rejects a $null backup path in PowerShell 5.1/7, so use a real backup name.
    for ($i=0; $i -lt 5; $i++) {
        try {
            if ([IO.File]::Exists($file)) { [IO.File]::Replace($tmp, $file, $bak) }
            else { [IO.File]::Move($tmp, $file) }
            if ([IO.File]::Exists($bak)) { [IO.File]::Delete($bak) }
            break
        } catch [IOException] { Start-Sleep -Milliseconds 30 }
    }
    if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
}

function Collect-Once([string]$dir) {
    $now = [DateTime]::UtcNow
    $defs = @(
        @{ key='orca'; root=(Join-Path $env:USERPROFILE '.orca');              proc='Orca' },
        @{ key='pi';   root=(Join-Path $env:USERPROFILE '.pi\agent\sessions');  proc=$null },
        @{ key='omp';  root=(Join-Path $env:USERPROFILE '.omp\agent\sessions'); proc=$null },
        @{ key='dsh';  root=(Join-Path $env:USERPROFILE '.dsh\sessions');       proc='DeepSeek Harness' }
    )
    $sources = [ordered]@{}
    foreach ($d in $defs) {
        $newest = Get-NewestWrite $d.root
        $running = if ($d.proc) { Test-Process $d.proc } else { $false }
        $age = if ($newest) { ($now - $newest).TotalSeconds } else { $null }
        if ($null -ne $age -and $age -lt 120) {
            $state = 'working'
        } elseif ($running) {
            $state = 'ready'
        } elseif ($null -ne $age) {
            $state = 'idle'
        } else {
            $state = 'missing'
        }
        $sources[$d.key] = @{
            state = $state
            stamp = if ($newest) { $newest.ToString('o') } else { $null }
        }
    }
    Write-AgentsJson $dir $sources
}

try {
    $deadline = [DateTime]::UtcNow.AddSeconds([Math]::Max(0, $LoopSeconds))
    do {
        Collect-Once $StateDirectory
        if ([DateTime]::UtcNow -ge $deadline) { break }
        Start-Sleep -Seconds $IntervalSeconds
    } while ($true)
} finally {
    if ($owned) { try { $mutex.ReleaseMutex() } catch {} }
    $mutex.Dispose()
}
exit 0
