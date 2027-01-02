$ErrorActionPreference='Stop'
$repo=Split-Path -Parent $PSScriptRoot
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('careerops-kit-test-'+[guid]::NewGuid().ToString('N'))
$count=0
function Check($condition,$label){if(-not $condition){throw $label};$script:count++}
function Must-Fail([scriptblock]$action,$label){$failed=$false;try{& $action | Out-Null}catch{$failed=$true};Check $failed $label}
try {
    foreach($file in Get-ChildItem -LiteralPath (Join-Path $repo 'scripts\windows') -Filter '*.ps1') {
        $tokens=$null;$errors=$null;[void][Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$tokens,[ref]$errors)
        Check ($errors.Count -eq 0) "Parse error: $($file.Name)"
    }
    & (Join-Path $repo 'scripts\windows\Initialize-Instance.ps1') -Destination $fixture | Out-Null
    Must-Fail {& (Join-Path $repo 'scripts\windows\Initialize-Instance.ps1') -Destination $fixture} 'Initializer overwrote an existing instance'
    Must-Fail {& (Join-Path $repo 'scripts\windows\Initialize-Instance.ps1') -Destination (Join-Path $repo 'private')} 'Initializer accepted data inside repo'
    $cfg=Get-Content -LiteralPath (Join-Path $fixture 'config.local.json') -Raw | ConvertFrom-Json
    . (Join-Path $fixture 'Common.ps1')
    . (Join-Path $fixture 'GetOnBrd.ps1')
    Check ($null -eq (Get-CareerOpsPortalOptions $cfg)) 'Portal must default off'
    Check ($null -eq (Get-CareerOpsPortalOptions ([pscustomobject]@{}))) 'Legacy config'
    Must-Fail {Get-CareerOpsPortalOptions ([pscustomobject]@{getonbrd_mcp='false'})} 'String boolean'
    $portal=Get-CareerOpsPortalOptions ([pscustomobject]@{getonbrd_mcp=$true})
    Check ($portal.Arguments.Count -eq 6 -and $portal.Arguments[5] -ceq "mcp_servers.careerops_gob.enabled_tools=['job_details']") 'Unexpected portal tools'
    Check ($portal.Arguments[3] -ceq "mcp_servers.careerops_gob.scopes=['mcp:pro.read']") 'Unexpected portal scope'
    foreach($file in 'docker/versions.env','ubuntu-kit/versions.env','docker/entry.sh','ubuntu-kit/recover.py'){
        Check (![IO.File]::ReadAllText((Join-Path $fixture $file)).Contains("`r")) 'Non-LF runtime'
    }
    Must-Fail {Assert-CareerOpsReady $fixture $cfg} 'Unconfigured instance passed readiness'
    Check ((Get-CareerOpsMutexName $fixture 'scan') -ne (Get-CareerOpsMutexName ($fixture+'-other') 'scan')) 'Instances share a mutex'
    . (Join-Path $fixture 'Estado-diario.ps1')
    $out=Join-Path $fixture 'resultados';Check (Test-Path (Join-Path $fixture 'docker\compose.yaml')) 'Missing Compose template'
    foreach($n in @('pipeline.md','respaldo.tar.gz.gpg')){Set-Content -LiteralPath (Join-Path $out $n) -Value 'fixture'}
    Set-Content -LiteralPath (Join-Path $out 'ultima.log') -Value 'New offers added: 0'
    function Decision($stamp,$now,$expect){Set-Content -LiteralPath (Join-Path $out 'ultima-ok') -Value $stamp;Check ((Get-CareerOpsDailyDecision $fixture ([DateTimeOffset]$now)) -eq $expect) "Daily decision: $stamp / $now"}
    Decision '20261126T214620Z' '2026-11-26T23:00:00Z' 'completada-hoy'
    Decision '20261125T214620Z' '2026-11-26T23:00:00Z' 'pendiente'
    Decision '20261125T214620Z' '2026-11-26T11:34:59Z' 'antes-del-horario'
    Decision '20261125T214620Z' '2026-11-26T11:35:00Z' 'pendiente'
    Decision '20261126T214620Z' '2026-11-28T16:00:00Z' 'fuera-de-dias-habiles'
    Decision '20261127T010000Z' '2026-11-26T23:00:00Z' 'completada-hoy'
    Decision 'invalid' '2026-11-26T23:00:00Z' 'pendiente'
    Set-Content -LiteralPath (Join-Path $out 'ultima.log') -Value 'interrupted'
    Decision '20261126T214620Z' '2026-11-26T23:00:00Z' 'pendiente'
    Set-Content -LiteralPath (Join-Path $out 'ultima.log') -Value 'New offers added: 0'
    Clear-Content -LiteralPath (Join-Path $out 'respaldo.tar.gz.gpg')
    Decision '20261126T214620Z' '2026-11-26T23:00:00Z' 'pendiente'
    Set-Content -LiteralPath (Join-Path $out 'respaldo.tar.gz.gpg') -Value 'fixture'
    Set-Content -LiteralPath (Join-Path $out 'ultima-completada') -Value '20261127T040000Z'
    Decision '20261127T020000Z' '2026-11-27T17:00:00Z' 'completada-hoy'
    $cfg.timezone='UTC';$cfg.start_time='00:00';$cfg.weekdays_only=$false
    $cfg | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $fixture 'config.local.json') -Encoding UTF8
    $today=[DateTimeOffset]::UtcNow.ToString('yyyy-MM-dd');$stamp=[DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ')
    Set-Content -LiteralPath (Join-Path $out 'ultima-ok') -Value $stamp
    $snapshot=(& (Join-Path $fixture 'Preparar-entrega.ps1') -CarpetaVM $fixture) | ConvertFrom-Json
    Check ($snapshot.fecha -eq $today -and $snapshot.sha256) 'Snapshot invalid'
    Add-Content -LiteralPath (Join-Path $out 'pipeline.md') -Value 'changed'
    Must-Fail {& (Join-Path $fixture 'Preparar-entrega.ps1') -CarpetaVM $fixture} 'Changed snapshot accepted'
    $state=Join-Path $fixture 'entrega-estado';New-Item -ItemType Directory $state | Out-Null
    $complete=Join-Path $state "$today.completa.json";$attempt=Join-Path $state "$today.intento.json"
    @{fecha=$today;corrida=$stamp;estado='completado';respaldo_verificado=$true;respaldo_id='fixture';correo_id='fixture';correo_en_inbox=$true} | ConvertTo-Json | Set-Content -LiteralPath $complete
    & (Join-Path $fixture 'Ejecutar-rutina.ps1') -CarpetaVM $fixture | Out-Null
    Check (-not (Test-Path -LiteralPath $attempt)) 'Completed day ran work'
    @{fecha=$today;corrida=$stamp;estado='completado';respaldo_verificado=$true;respaldo_id='fixture';correo_en_inbox=$false} | ConvertTo-Json | Set-Content -LiteralPath $complete
    Must-Fail {& (Join-Path $fixture 'Ejecutar-rutina.ps1') -CarpetaVM $fixture} 'Unconfirmed delivery accepted'
    Remove-Item -LiteralPath $complete
    @{fecha=$today;proximo=[DateTimeOffset]::UtcNow.AddHours(1).ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath $attempt
    $before=(Get-FileHash -LiteralPath $attempt).Hash
    & (Join-Path $fixture 'Ejecutar-rutina.ps1') -CarpetaVM $fixture | Out-Null
    Check ((Get-FileHash -LiteralPath $attempt).Hash -eq $before) 'Backoff changed state'
    Remove-Item -LiteralPath $attempt
    Must-Fail {& (Join-Path $fixture 'Ejecutar-rutina.ps1') -CarpetaVM $fixture} 'Unauthorized fresh run accepted'
    $retry=Get-Content -LiteralPath $attempt -Raw | ConvertFrom-Json
    Check (([DateTimeOffset]$retry.proximo - [DateTimeOffset]::UtcNow).TotalHours -gt 3.9) 'Configured backoff missing'
    Write-Output "PASS: $count offline checks; no VM, email, agent or task was started."
} finally {
    if(Test-Path -LiteralPath $fixture){
        $resolved=[IO.Path]::GetFullPath($fixture);$temp=[IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')+'\'
        if(-not $resolved.StartsWith($temp,[StringComparison]::OrdinalIgnoreCase) -or (Split-Path $resolved -Leaf) -notlike 'careerops-kit-test-*'){throw 'Unsafe test cleanup target'}
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
