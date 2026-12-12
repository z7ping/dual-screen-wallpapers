param(
    [Parameter(Mandatory=$true)][ValidateSet('codex','claude')][string]$Source,
    [Parameter(Mandatory=$true)][string]$StateDirectory
)
# Observe only. Never output a hook decision or fail the agent.
$ErrorActionPreference = 'Stop'
$tmp = $null
try {
    $payload = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $state = switch ($payload.hook_event_name) {
        'SessionStart' { 'ready' }
        'UserPromptSubmit' { 'working' }
        'PreToolUse' { 'tool' }
        'PostToolUse' { 'working' }
        'PostToolUseFailure' { 'working' }
        'PermissionRequest' { 'waiting' }
        'Stop' { 'idle' }
        'SessionEnd' { 'ended' }
        'Interrupt' { 'interrupted' }
        default { 'unknown' }
    }
    if (-not [IO.Directory]::Exists($StateDirectory)) { exit 0 }
    $file = Join-Path $StateDirectory ($Source + '.json')
    $tmp = Join-Path $StateDirectory ([Guid]::NewGuid().ToString('N') + '.tmp')
    # No prompt, path, session ID, arguments, tool outputs or credentials.
    $json = @{version=1;source=$Source;state=$state;updatedAt=[DateTime]::UtcNow.ToString('o')} | ConvertTo-Json -Compress
    [IO.File]::WriteAllText($tmp,$json,(New-Object System.Text.UTF8Encoding($false)))
    # File.Replace rejects a $null backup path in Windows PowerShell/pwsh, so use a real backup name.
    $bak = $file + '.bak'
    for ($i=0;$i -lt 5;$i++) {
        try {
            if ([IO.File]::Exists($file)) { [IO.File]::Replace($tmp,$file,$bak) }
            else { [IO.File]::Move($tmp,$file) }
            if ([IO.File]::Exists($bak)) { [IO.File]::Delete($bak) }
            break
        } catch [IO.IOException] { Start-Sleep -Milliseconds 30 }
    }
} catch {
    # Telemetry is optional and must never block or alter the agent.
} finally {
    if ($tmp -and [IO.File]::Exists($tmp)) { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
}
exit 0
