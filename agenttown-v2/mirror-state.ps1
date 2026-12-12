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
# Read only from the existing V1 state directory. Never change Hooks or V1 files.
$names = @('codex.json','claude.json','agents.json','hermes.json','workbuddy.json')
$deadline = [DateTime]::UtcNow.AddSeconds($LoopSeconds)
do {
    foreach ($name in $names) {
        $from = Join-Path $src $name
        $to = Join-Path $dst $name
        $tmp = Join-Path $dst ([Guid]::NewGuid().ToString('N') + '.tmp')
        $bak = $tmp + '.bak'
        try {
            if (-not [IO.File]::Exists($from)) { continue }
            $bytes = [IO.File]::ReadAllBytes($from)
            if ([IO.File]::Exists($to)) {
                $old = [IO.File]::ReadAllBytes($to)
                if ([Convert]::ToBase64String($old) -eq [Convert]::ToBase64String($bytes)) { continue }
            }
            [IO.File]::WriteAllBytes($tmp,$bytes)
            if ([IO.File]::Exists($to)) { [IO.File]::Replace($tmp,$to,$bak) }
            else { [IO.File]::Move($tmp,$to) }
        } catch { Write-Warning ('Cannot mirror ' + $name + ': ' + $_.Exception.Message) }
        finally {
            if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) }
            if ([IO.File]::Exists($bak)) { [IO.File]::Delete($bak) }
        }
    }
    if ([DateTime]::UtcNow -ge $deadline) { break }
    Start-Sleep -Seconds $IntervalSeconds
} while ($true)
