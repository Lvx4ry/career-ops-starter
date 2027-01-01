function Get-CareerOpsSettings {
    param([string]$Root=$PSScriptRoot)
    $path=Join-Path $Root 'config.local.json'
    if (-not (Test-Path -LiteralPath $path)) { throw 'Missing config.local.json. Run Initialize-Instance and configure the instance.' }
    $c=Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($c.instance_id -notmatch '^[a-zA-Z0-9_-]{1,48}$') { throw 'Invalid instance_id.' }
    [void][TimeZoneInfo]::FindSystemTimeZoneById($c.timezone)
    if ($c.start_time -notmatch '^([01][0-9]|2[0-3]):[0-5][0-9]$') { throw 'Invalid start_time.' }
    if ($c.check_minutes -lt 5 -or $c.retry_hours -lt 1) { throw 'Invalid retry schedule.' }
    if ($c.runtime -and $c.runtime -cnotin @('vmware','docker')) { throw 'Unknown runtime' }
    if ($c.runtime -ceq "docker" -and $c.instance_id -cnotmatch "^[a-z0-9][a-z0-9_-]*$") { throw "Docker requires a unique lowercase instance_id." }
    return $c
}
function Get-CareerOpsMutexName {
    param([string]$Root,[string]$Kind)
    $sha=[Security.Cryptography.SHA256]::Create()
    try { $bytes=$sha.ComputeHash([Text.Encoding]::UTF8.GetBytes([IO.Path]::GetFullPath($Root).ToLowerInvariant())) }
    finally { $sha.Dispose() }
    return 'Local\CareerOps_'+$Kind+'_'+([BitConverter]::ToString($bytes).Replace('-','').Substring(0,16))
}
function Resolve-CareerOpsPath {
    param([string]$Root,[string]$Path)
    if ([IO.Path]::IsPathRooted($Path)) { return $Path }
    return Join-Path $Root $Path
}
function Assert-CareerOpsReady {
    param([string]$Root,$Config)
    if (-not $Config.mail.authorized -or -not $Config.backup.authorized) { throw 'Authorize the summary recipient and private backup destination in config.local.json first.' }
    foreach($address in @($Config.mail.sender,$Config.mail.recipient)) {
        if (-not $address -or $address -notmatch '^[^\s@]+@[^\s@]+\.[^\s@]+$' -or $address -match '@example\.') { throw 'Configure real summary email addresses.' }
    }
    if (-not $Config.backup.folder_id) { throw 'Complete backup settings.' }
    foreach($name in @('profile.yml','criterio.txt','cv.md','voice.md')) {
        $file=Join-Path (Join-Path $Root 'private') $name
        if (-not (Test-Path -LiteralPath $file) -or (Get-Item -LiteralPath $file).Length -eq 0) { throw "Missing private/$name" }
        $body=Get-Content -LiteralPath $file -Raw -Encoding UTF8
        if ($body -match 'configure-before-use|Example Candidate|Replace this template|Ask the candidate') { throw "Personalize private/$name before activation." }
    }
    if ($Config.runtime -ceq 'docker') {
        if (!(Test-Path -LiteralPath (Join-Path $Root 'docker\compose.yaml'))) { throw 'Missing Compose file' }
        [void](Get-Command docker.exe -CommandType Application -ErrorAction Stop)
        return
    }
    if (-not $Config.vm.vmx -or $Config.vm.ssh_user -notmatch '^[a-z_][a-z0-9_-]*[$]?$' -or $Config.vm.host_key_alias -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid VM settings.' }
    foreach($p in @($Config.vm.vmrun,$Config.vm.vmx,(Resolve-CareerOpsPath $Root $Config.vm.ssh_key),(Resolve-CareerOpsPath $Root $Config.vm.known_hosts))) {
        if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { throw 'A configured VM/SSH file does not exist.' }
    }
}
