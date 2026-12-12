param([Parameter(Mandatory=$true)][string]$StateDirectory)
$ErrorActionPreference = 'Stop'
$dir = (Resolve-Path -LiteralPath $StateDirectory).Path
if (-not (Test-Path -LiteralPath (Join-Path $dir 'agenttown.html'))) { throw 'Select the folder containing the imported agenttown.html.' }
$script = Join-Path $PSScriptRoot 'write-state.ps1'
if ($dir -match '["%!\r\n]' -or $script -match '["%!\r\n]') { throw 'Use a path without quote, percent or exclamation characters.' }
foreach ($source in @('codex','claude')) {
    $events = @('SessionStart','UserPromptSubmit','PreToolUse','PostToolUse','PermissionRequest','Stop','SessionEnd')
    if ($source -eq 'codex') { $events += 'Interrupt' }
    else { $events += 'PostToolUseFailure' }
    $hooks = [ordered]@{}
    foreach ($event in $events) {
        $command = 'powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -File "' + $script + '" -Source ' + $source + ' -StateDirectory "' + $dir + '"'
        $hooks[$event] = @(@{hooks=@(@{type='command';command=$command;timeout=5})})
    }
    $config = @{hooks=$hooks} | ConvertTo-Json -Depth 8
    $target = Join-Path $PSScriptRoot ($source + '.hooks.generated.json')
    [IO.File]::WriteAllText($target,$config,(New-Object System.Text.UTF8Encoding($false)))
    Write-Host "Generated: $target (merge manually; no existing configuration changed)"
}
