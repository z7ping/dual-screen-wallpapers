[CmdletBinding(DefaultParameterSetName='Install')]
param(
    [Parameter(Mandatory=$true,ParameterSetName='Install')][string]$SourceDirectory,
    [Parameter(Mandatory=$true,ParameterSetName='Install')][string]$StateDirectory,
    [Parameter(Mandatory=$true,ParameterSetName='Uninstall')][switch]$Uninstall
)
$ErrorActionPreference='Stop'
$sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$name='AgentTown-V2-StateMirror-'+$sid
if ($Uninstall) {
    if (Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue) {
        Stop-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue
        Unregister-ScheduledTask -TaskName $name -Confirm:$false
    }
    Write-Host 'V2 mirror removed. Original collector and Hooks unchanged.'
    return
}
$src=(Resolve-Path -LiteralPath $SourceDirectory).ProviderPath.TrimEnd('\')
$dst=(Resolve-Path -LiteralPath $StateDirectory).ProviderPath.TrimEnd('\')
if ($src -eq $dst) { throw 'Source and destination must differ; no mirror is needed for a shared directory.' }
if (-not (Test-Path -LiteralPath (Join-Path $dst 'agenttown-v2.html') -PathType Leaf)) { throw 'Choose the actual Lively V2 wallpaper folder containing agenttown-v2.html.' }
if (-not (@('codex.json','claude.json','agents.json') | Where-Object { Test-Path -LiteralPath (Join-Path $src $_) -PathType Leaf })) { throw 'No original AgentTown status files found in SourceDirectory.' }
$mirror=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot 'mirror-state.ps1')).ProviderPath
# Initial copy before registering. Leave the old collector and all old files untouched.
& $mirror -SourceDirectory $src -StateDirectory $dst
$exe=Join-Path $env:SystemRoot 'System32\conhost.exe'
# conhost --headless: -WindowStyle Hidden still flashes a WT window ~2s on Win11 (measured).
$arguments='--headless powershell.exe -NoProfile -NonInteractive -WindowStyle Hidden -File "{0}" -SourceDirectory "{1}" -StateDirectory "{2}" -LoopSeconds 55 -IntervalSeconds 2' -f $mirror,$src,$dst
$action=New-ScheduledTaskAction -Execute $exe -Argument $arguments
$trigger=New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) -RepetitionInterval (New-TimeSpan -Minutes 1)
$principal=New-ScheduledTaskPrincipal -UserId $sid -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 2) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Read-only mirror from original AgentTown to V2' -Force | Out-Null
Start-ScheduledTask -TaskName $name
Write-Host "V2 mirror installed: $name"
