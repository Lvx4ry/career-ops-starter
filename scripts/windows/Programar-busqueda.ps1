param([string]$CarpetaVM = $PSScriptRoot)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')
$config = Get-CareerOpsSettings -Root $CarpetaVM
Assert-CareerOpsReady -Root $CarpetaVM -Config $config
$gate=Get-Content -LiteralPath (Join-Path $CarpetaVM 'retest-completo.json') -Raw | ConvertFrom-Json
if($gate.estado -ne 'aprobado' -or -not $gate.autorizacion_drive){throw 'Complete the acceptance checks before scheduling.'}
$script = Join-Path $CarpetaVM 'Ejecutar-rutina.ps1'
if (-not (Test-Path -LiteralPath $script)) { throw 'Falta el script de busqueda.' }
$launcher = Join-Path $CarpetaVM 'Iniciar-rutina.js'
if (-not (Test-Path -LiteralPath $launcher)) { throw 'Falta el iniciador sin consola.' }
$cuenta = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$accion = New-ScheduledTaskAction -Execute "$env:WINDIR\System32\wscript.exe" -Argument ('//B //NoLogo "'+$launcher+'"') -WorkingDirectory $CarpetaVM
$dias = 'Monday','Tuesday','Wednesday','Thursday','Friday'
$horario = if($config.weekdays_only){New-ScheduledTaskTrigger -Weekly -DaysOfWeek $dias -At $config.start_time}else{New-ScheduledTaskTrigger -Daily -At $config.start_time}
$inicioSesion = New-ScheduledTaskTrigger -AtLogOn -User $cuenta
$recuperacion = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes($config.check_minutes)) -RepetitionInterval (New-TimeSpan -Minutes $config.check_minutes)
$opciones = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 2) -RestartCount 2 -RestartInterval (New-TimeSpan -Minutes 10)
$usuario = New-ScheduledTaskPrincipal -UserId $cuenta -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName ('Career-Ops - '+$config.instance_id) -Action $accion -Trigger @($horario,$inicioSesion,$recuperacion) -Settings $opciones -Principal $usuario -Description 'Busqueda y entrega una vez por día hábil. Recupera al iniciar sesión; el chequeo local cada 30 min no usa IA si terminó o espera reintento.' -Force | Select-Object TaskName,State
