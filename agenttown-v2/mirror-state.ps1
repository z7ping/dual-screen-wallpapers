param(
    [Parameter(Mandatory=$true)][string]$SourceDirectory,
    [Parameter(Mandatory=$true)][string]$StateDirectory,
    [ValidateRange(0,3600)][int]$LoopSeconds = 0,
    [ValidateRange(1,60)][int]$IntervalSeconds = 2
)
$ErrorActionPreference = 'Stop'
$src = (Resolve-Path -LiteralPath $SourceDirectory).ProviderPath
$dst = (Resolve-Path -LiteralPath $StateDirectory).ProviderPath
if ($src -eq $dst) { throw 'Source and destination must be different.' }
if (-not (Test-Path -LiteralPath (Join-Path $dst 'agenttown-v2.html') -PathType Leaf)) { throw 'Destination must contain agenttown-v2.html.' }
# Original collector remains authoritative. Optional probes only publish their own observations and timestamps.
# Keep the two-script installation self-contained. Match the renderer's slot defaults.
$defaults = [ordered]@{
    'upper-1' = @('codex','hook')
    'upper-2' = @('claude','hook')
    'upper-3' = @('hermes','optional')
    'upper-4' = @('pi','poll')
    'lower-1' = @('dsh','poll')
    'lower-2' = @('omp','poll')
    'lower-3' = @('workbuddy','optional')
    'lower-4' = @('orca','poll')
}
$names = @('agents.json')
$probes = @()
$assignments = @{}
$configPath = Join-Path $dst 'agenttown-config.json'
if (Test-Path -LiteralPath $configPath -PathType Leaf) {
    try {
        $cfg = Get-Content -Raw -LiteralPath $configPath -Encoding UTF8 | ConvertFrom-Json
        $numberTypes = @([int], [long], [double], [decimal])
        if ($null -eq $cfg -or $cfg -is [array] -or $null -eq $cfg.version -or
            $cfg.version.GetType() -notin $numberTypes -or $cfg.version -ne 1 -or
            $cfg.slots -isnot [array] -or $cfg.slots.Count -gt 8) { throw 'Invalid V2 configuration' }
        if ($null -ne $cfg.fps -and ($cfg.fps.GetType() -notin $numberTypes -or $cfg.fps -notin @(12,30,60))) { throw 'Invalid fps' }
        foreach ($slot in $cfg.slots) {
            $key = $slot.slot
            if ($key -isnot [string] -or $key -cnotin $defaults.Keys -or $assignments.ContainsKey($key)) { throw 'Invalid or duplicate slot' }
            $fields = $slot.PSObject.Properties.Name
            if ('id' -cnotin $fields) { $slot | Add-Member NoteProperty id $defaults[$key][0] }
            if ('source' -cnotin $fields) { $slot | Add-Member NoteProperty source $defaults[$key][1] }
            if ($slot.id -isnot [string] -or $slot.id -cnotmatch '^[a-z0-9][a-z0-9_-]{0,39}\z' -or $slot.id -in @('agents','probe-agents','agenttown-config','mirror-observations')) { throw 'Invalid agent ID' }
            if ($slot.source -isnot [string] -or $slot.source -cnotin @('hook','optional','poll','probe','local')) { throw 'Invalid source' }
            if ('enabled' -cin $fields -and $slot.enabled -isnot [bool]) { throw 'Invalid enabled flag' }
            if ('name' -cin $fields -and ($slot.name -isnot [string] -or -not $slot.name.Trim() -or $slot.name.Length -gt 32)) { throw 'Invalid agent name' }
            $assignments[$key] = $slot
        }
        $ids = @{}
        foreach ($key in $defaults.Keys) {
            $slot = $assignments[$key]
            if ($slot.enabled -eq $false) { continue }
            $id = if ($slot) { $slot.id } else { $defaults[$key][0] }
            if ($ids.ContainsKey($id)) { throw 'Duplicate agent ID' }
            $ids[$id] = $true
        }
    } catch {
        $assignments = @{}
        Write-Warning ('Ignoring invalid V2 configuration: ' + $_.Exception.Message)
    }
}
foreach ($key in $defaults.Keys) {
    $slot = $assignments[$key]
    if ($slot.enabled -eq $false) { continue }
    $id, $source = $defaults[$key]
    if ($slot) { $id = $slot.id; $source = $slot.source }
    if ($source -eq 'probe') { $probes += $slot }
    elseif ($source -in @('hook','optional')) { $names += ($id + '.json') }
}
$names = @($names | Select-Object -Unique)
function Write-Atomic([string]$path,[byte[]]$bytes) {
    if ([IO.File]::Exists($path)) {
        $old=[IO.File]::ReadAllBytes($path)
        if ([Convert]::ToBase64String($old) -eq [Convert]::ToBase64String($bytes)) { return }
    }
    $tmp=Join-Path $dst ([Guid]::NewGuid().ToString('N') + '.tmp'); $bak=$tmp+'.bak'
    try {
        [IO.File]::WriteAllBytes($tmp,$bytes)
        for ($i=0;$i -lt 4;$i++) {
            try {
                if ([IO.File]::Exists($path)) { [IO.File]::Replace($tmp,$path,$bak) }
                else { [IO.File]::Move($tmp,$path) }
                return
            } catch [IO.IOException] { if ($i -eq 3) { throw }; Start-Sleep -Milliseconds 40 }
        }
    } finally {
        if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
        if ([IO.File]::Exists($bak)) { [IO.File]::Delete($bak) }
    }
}
function Observe-Probe($slot,[datetime]$now) {
    $running=$false; $stamp=$null; $readable=$false; $scanComplete=$true
    if ($slot.processName -is [string] -and $slot.processName.Trim() -and $slot.processName.Length -le 100 -and $slot.processName -notmatch '[*?\[\]]') {
        # Process existence is a weak observation, not execution.
        $running=$null -ne (Get-Process -Name $slot.processName -ErrorAction SilentlyContinue | Select-Object -First 1)
    }
    if ($slot.sessionDirectory -is [string] -and $slot.sessionDirectory.Trim()) {
        try {
            $path=[Environment]::ExpandEnvironmentVariables($slot.sessionDirectory)
            if ([IO.Path]::IsPathRooted($path) -and $path -notmatch '^\\\\' -and [IO.Directory]::Exists($path)) {
                $readable=$true; $count=0
                # Bounded, non-recursive metadata inspection. Never read session contents.
                foreach ($file in [IO.Directory]::EnumerateFiles($path)) {
                    $count++; if ($count -gt 512) { $scanComplete=$false; break }
                    $t=[IO.File]::GetLastWriteTimeUtc($file)
                    if ($null -eq $stamp -or $t -gt $stamp) { $stamp=$t }
                }
            }
        } catch { $scanComplete=$false }
    }
    $state='missing'
    if ($stamp -and $stamp -le $now -and ($now-$stamp).TotalSeconds -lt 120) { $state='working' }
    elseif ($running) { $state='ready' }
    elseif (-not $scanComplete) { $state='unknown' }
    elseif ($readable -and $stamp) { $state='idle' }
    return @{state=$state;stamp=if($stamp){$stamp.ToString('o')}else{$null}}
}
function Write-Probes {
    $now=[DateTime]::UtcNow; $sources=[ordered]@{}
    foreach ($probe in $probes) { $sources[$probe.id]=Observe-Probe $probe $now }
    $value=@{version=1;updatedAt=$now.ToString('o');sources=$sources} | ConvertTo-Json -Compress -Depth 4
    Write-Atomic (Join-Path $dst 'probe-agents.json') ([Text.Encoding]::UTF8.GetBytes($value))
}
# Snapshot only approved status fields; never overwrite direct V2 adapter files.
function Read-Observation([string]$name) {
    $from=Join-Path $src $name
    try { $bytes=[IO.File]::ReadAllBytes($from) }
    catch [IO.FileNotFoundException] { return @{state='missing'} }
    catch [IO.DirectoryNotFoundException] { return @{state='missing'} }
    catch { return @{state='offline'} }
    try {
        $row=[Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json
        if ($null -eq $row -or $row.version -ne 1) { return @{state='unknown'} }
        if ($name -eq 'agents.json') {
            if ($null -eq $row.sources -or $row.sources -isnot [System.Management.Automation.PSCustomObject]) { return @{state='unknown'} }
            $clean=[ordered]@{}
            foreach ($prop in $row.sources.PSObject.Properties) {
                if ($prop.Name -notmatch '^[a-z0-9][a-z0-9_-]{0,39}$') { continue }
                $v=$prop.Value
                if ($null -eq $v -or $v.state -notin @('working','ready','idle','missing','unknown')) { $clean[$prop.Name]=@{state='unknown'}; continue }
                $clean[$prop.Name]=@{state=$v.state;stamp=$v.stamp}
            }
            return @{state='ok';data=@{version=1;updatedAt=$row.updatedAt;sources=$clean}}
        }
        if ($row.source -ne [IO.Path]::GetFileNameWithoutExtension($name) -or $row.state -notin @('ready','working','tool','waiting','idle','ended','interrupted','unknown')) { return @{state='unknown'} }
        $event=@{version=1;source=$row.source;state=$row.state;updatedAt=$row.updatedAt}
        # Keep only known tool identifiers; never copy arguments, prompts or arbitrary descriptions.
        if ($row.state -eq 'tool' -and $row.toolName -is [string] -and $row.toolName -cin @('Read','read','read_file','Write','write','write_file','Edit','edit','apply_patch','Bash','exec_command','bash','Grep','grep','Glob','glob','WebSearch','WebFetch','web_search','Agent','Task')) { $event.toolName=$row.toolName }
        return @{state='ok';data=$event}
    } catch { return @{state='unknown'} }
}
function Write-MirrorSnapshot {
    $files=[ordered]@{}
    foreach ($name in $names) { $files[$name]=Read-Observation $name }
    $payload=@{version=1;updatedAt=[DateTime]::UtcNow.ToString('o');files=$files} | ConvertTo-Json -Compress -Depth 8
    Write-Atomic (Join-Path $dst 'mirror-observations.json') ([Text.Encoding]::UTF8.GetBytes($payload))
}
$deadline=[DateTime]::UtcNow.AddSeconds($LoopSeconds); $nextProbe=[DateTime]::MinValue
do {
    try { Write-MirrorSnapshot } catch { Write-Warning ('Cannot publish mirror observation: ' + $_.Exception.Message) }
    if ($probes.Count -gt 0 -and [DateTime]::UtcNow -ge $nextProbe) {
        try { Write-Probes } catch { Write-Warning ('Cannot collect optional probes: ' + $_.Exception.Message) }
        $nextProbe=[DateTime]::UtcNow.AddSeconds(10)
    }
    if ([DateTime]::UtcNow -ge $deadline) { break }
    Start-Sleep -Seconds $IntervalSeconds
} while ($true)
