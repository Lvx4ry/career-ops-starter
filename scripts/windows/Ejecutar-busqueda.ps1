param([string]$CarpetaVM = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-CareerOpsSettings -Root $CarpetaVM
. (Join-Path $PSScriptRoot 'Estado-diario.ps1')
$vmrun = $config.vm.vmrun
$vmx = $config.vm.vmx
$resultados = Join-Path $CarpetaVM 'resultados'
New-Item -ItemType Directory -Force -Path $resultados | Out-Null
$mutex = New-Object Threading.Mutex($false, (Get-CareerOpsMutexName $CarpetaVM 'scan'))
try { $bloqueado = $mutex.WaitOne(0) }
catch [Threading.AbandonedMutexException] { $bloqueado = $true }
if (-not $bloqueado) { $mutex.Dispose(); exit 0 }
$marcaInicio = Join-Path $CarpetaVM 'encendida-por-busqueda'
# A stale marker after a crash is not ownership of a currently running VM.
$iniciada = $false
try {
    $decision = Get-CareerOpsDailyDecision -CarpetaVM $CarpetaVM
    if ($decision -ne 'pendiente') { Write-Output "Career-Ops: $decision"; return }
    if ($config.runtime -ceq 'docker') {
        $compose = Join-Path $CarpetaVM 'docker\compose.yaml'
        $project = 'cops-' + $config.instance_id.ToLowerInvariant()
        $eval = Join-Path $CarpetaVM 'evaluaciones.json'
        $staged = Join-Path $resultados 'evaluaciones.json'
        if (Test-Path -LiteralPath $eval) { Copy-Item -LiteralPath $eval -Destination $staged -Force }
        elseif (Test-Path -LiteralPath $staged) { throw 'Review stale evaluations before scanning.' }
        & docker.exe compose -p $project -f $compose run --rm -T scanner scan
        if ($LASTEXITCODE -ne 0) { throw 'Docker scan failed.' }
        $done = Join-Path $resultados 'ultima-completada'
        Set-Content -LiteralPath "$done.partial" -Value ([DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ'))
        Move-Item -LiteralPath "$done.partial" -Destination $done -Force
        return
    }
    $activas = @(& $vmrun -T ws list)
    if ($LASTEXITCODE) { throw 'VMware no pudo enumerar las máquinas.' }
    if ($activas -notcontains $vmx) {
        Set-Content -LiteralPath $marcaInicio -Value (Get-Date -Format o)
        $iniciada = $true
        & $vmrun -T ws start $vmx nogui
        if ($LASTEXITCODE) { throw 'Falló el arranque de Ubuntu.' }
    }
    $direccion = (& $vmrun -T ws getGuestIPAddress $vmx -wait | Select-Object -Last 1)
    if ($LASTEXITCODE -or $direccion -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw 'No se pudo obtener la dirección de Ubuntu.' }
    $destino = "$($config.vm.ssh_user)@$direccion"
    $knownHosts = (Resolve-CareerOpsPath $CarpetaVM $config.vm.known_hosts).Replace('\','/')
    $opts = @('-o','BatchMode=yes','-o','ConnectTimeout=12','-o','StrictHostKeyChecking=yes','-o',('HostKeyAlias='+$config.vm.host_key_alias),'-o',("UserKnownHostsFile=$knownHosts"),'-i',(Resolve-CareerOpsPath $CarpetaVM $config.vm.ssh_key))
    $conectada = $false
    foreach ($i in 1..12) {
        & ssh.exe @opts $destino true
        if ($LASTEXITCODE -eq 0) { $conectada = $true; break }
        Start-Sleep -Seconds 5
    }
    if (-not $conectada) { throw 'Ubuntu no respondió por su red privada.' }
    foreach ($nombre in 'Common.ps1','config.local.json','Ejecutar-busqueda.ps1','Estado-diario.ps1','Programar-busqueda.ps1','Preparar-entrega.ps1','Ejecutar-rutina.ps1','Iniciar-rutina.js','Entrega-schema.json','Entrega-autonoma.txt','buscar.sh') {
        & scp.exe @opts -q (Join-Path $PSScriptRoot $nombre) "${destino}:kit/$nombre"
        if ($LASTEXITCODE) { throw "Falló la actualización de $nombre en el respaldo." }
    }
    foreach ($nombre in 'evaluaciones.json') {
        $localState = Join-Path $CarpetaVM $nombre
        if (Test-Path -LiteralPath $localState) {
            & scp.exe @opts -q $localState "${destino}:career-ops/data/$nombre"
            if ($LASTEXITCODE) { throw "Falló el respaldo del estado de $nombre." }
        }
    }
    & scp.exe @opts -q (Join-Path $CarpetaVM 'private\criterio.txt') "${destino}:career-ops/data/private/criterio.txt"
    if ($LASTEXITCODE) { throw 'Failed to sync criteria.' }
    & ssh.exe @opts $destino 'bash ~/kit/buscar.sh'
    if ($LASTEXITCODE) { throw 'Career-Ops no completó la corrida. Revisar el registro en Ubuntu.' }
    foreach ($archivo in @('pipeline.md','ultima.log','respaldo.tar.gz.gpg','ultima-ok')) {
        $final = Join-Path $resultados $archivo
        & scp.exe @opts -q "${destino}:resultados/$archivo" "$final.partial"
        if ($LASTEXITCODE) { throw "Falló la copia de $archivo." }
        Move-Item -LiteralPath "$final.partial" -Destination $final -Force
    }
    $completada = Join-Path $resultados 'ultima-completada'
    Set-Content -LiteralPath "$completada.partial" -Value ([DateTimeOffset]::UtcNow.ToString('yyyyMMddTHHmmssZ'))
    Move-Item -LiteralPath "$completada.partial" -Destination $completada -Force
} catch {
    Add-Content -LiteralPath (Join-Path $resultados 'errores.log') -Value ("$(Get-Date -Format o) $_")
    throw
} finally {
    try {
        if ($iniciada) {
            $activas = @(& $vmrun -T ws list)
            if ($LASTEXITCODE) { throw 'No se pudo comprobar el apagado de Ubuntu.' }
            if ($activas -contains $vmx) {
                & $vmrun -T ws stop $vmx soft
                if ($LASTEXITCODE) { throw 'No se pudo apagar Ubuntu; se reintentará en la próxima corrida.' }
            }
            Remove-Item -LiteralPath $marcaInicio -ErrorAction SilentlyContinue
        }
    } finally {
        $mutex.ReleaseMutex()
        $mutex.Dispose()
    }
}
