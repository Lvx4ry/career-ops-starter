param([Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference='Stop'
$repo=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..')).TrimEnd('\')
$dest=[IO.Path]::GetFullPath($Destination).TrimEnd('\')
if($dest.Equals($repo,[StringComparison]::OrdinalIgnoreCase) -or $dest.StartsWith($repo+'\',[StringComparison]::OrdinalIgnoreCase)){throw 'Create the personal instance outside the repository.'}
if(Test-Path -LiteralPath $dest){throw 'Choose a new empty instance path; existing destinations are not overwritten.'}
New-Item -ItemType Directory -Path $dest | Out-Null
foreach($d in @('private','ubuntu-kit')){New-Item -ItemType Directory -Path (Join-Path $dest $d) | Out-Null}
foreach($file in Get-ChildItem -LiteralPath $PSScriptRoot -File){if($file.Name -ne 'Initialize-Instance.ps1'){Copy-Item -LiteralPath $file.FullName -Destination $dest}}
Copy-Item -LiteralPath (Join-Path $repo 'scripts\docker') -Destination (Join-Path $dest 'docker') -Recurse
New-Item -ItemType Directory -Path (Join-Path $dest 'resultados') | Out-Null
Copy-Item -LiteralPath (Join-Path $repo 'config\config.example.json') -Destination (Join-Path $dest 'config.local.json')
Copy-Item -LiteralPath (Join-Path $repo 'config\Entrega-schema.json') -Destination $dest
Copy-Item -LiteralPath (Join-Path $repo 'prompts\Entrega-autonoma.txt') -Destination $dest
foreach($map in @(@('profile.example.yml','profile.yml'),@('criterio.example.txt','criterio.txt'),@('voice.example.md','voice.md'),@('cv.example.md','cv.md'))){Copy-Item -LiteralPath (Join-Path $repo ('config\'+$map[0])) -Destination (Join-Path $dest ('private\'+$map[1]))}
Copy-Item -LiteralPath (Join-Path $repo 'config\portals.example.yml') -Destination (Join-Path $dest 'ubuntu-kit\portals.yml')
Copy-Item -LiteralPath (Join-Path $repo 'config\upstream-package-lock.json') -Destination (Join-Path $dest 'ubuntu-kit\package-lock.json')
foreach($file in Get-ChildItem -LiteralPath (Join-Path $repo 'scripts\ubuntu') -File){Copy-Item -LiteralPath $file.FullName -Destination (Join-Path $dest 'ubuntu-kit')}
Copy-Item -LiteralPath (Join-Path $repo 'scripts\ubuntu\buscar.sh') -Destination $dest
@{estado='pendiente';autorizacion_drive=$false;checks=@()} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $dest 'retest-completo.json') -Encoding UTF8
# Only public build inputs. Never use the private instance as build context.
foreach($name in 'install.sh','versions.env','package-lock.json'){
    Copy-Item -LiteralPath (Join-Path $dest "ubuntu-kit/$name") -Destination (Join-Path $dest "docker/$name")
}
foreach($dir in 'docker','ubuntu-kit'){
    foreach($file in Get-ChildItem -LiteralPath (Join-Path $dest $dir) -File){
        if($file.Extension -in '.env','.sh','.py','.yaml'){
            $body=[IO.File]::ReadAllText($file.FullName).Replace("`r`n","`n")
            [IO.File]::WriteAllText($file.FullName,$body,[Text.UTF8Encoding]::new($false))
        }
    }
}
Write-Output "Instance created at $dest. Configure private files, runtime, mail and backup; complete acceptance checks before scheduling."
