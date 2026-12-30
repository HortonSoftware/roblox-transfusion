# Puts transfusion.exe into this user's own folder and on their PATH. No administrator, nothing else.
#   irm https://hortonsoftware.github.io/roblox-transfusion/install.ps1 | iex
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue' # its bar makes Windows PowerShell slow
    $from = 'https://github.com/HortonSoftware/roblox-transfusion/releases/latest/download/roblox-transfusion-windows-x86_64.zip'
    $dir = "$env:LOCALAPPDATA\Programs\roblox-transfusion"
    $exe = "$dir\transfusion.exe"
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        New-Item -ItemType Directory -Force "$dir\new" | Out-Null
        Invoke-WebRequest -UseBasicParsing $from -OutFile "$dir\new.zip"
        # from inside: this tar opens no path with letters that the code page lacks, and a user may be called so
        Push-Location "$dir\new"
        & "$env:SystemRoot\System32\tar.exe" -xf ..\new.zip
        Pop-Location
        if ($LASTEXITCODE -ne 0) { throw 'what came is not the zip of a release.' }
        # Windows writes over no running program, but lets it have another name
        if (Test-Path $exe) { Rename-Item $exe "$([guid]::NewGuid()).old" }
        Copy-Item "$dir\new\*" $dir -Recurse -Force

        # as it is written there, with its %NAMES%
        $path = (Get-Item HKCU:\Environment).GetValue('Path', '', 'DoNotExpandEnvironmentNames')
        if ([Environment]::ExpandEnvironmentVariables($path).Split(';').TrimEnd('\') -notcontains $dir) {
            Set-ItemProperty HKCU:\Environment Path ("$($path.TrimEnd(';'));$dir".TrimStart(';')) -Type ExpandString
            # tells open programs of the change; $null would come as '', which makes a variable since PowerShell 7.5
            [Environment]::SetEnvironmentVariable('TRANSFUSION_NONE', [NullString]::Value, 'User')
        }
        if ($env:Path.Split(';') -notcontains $dir) { $env:Path += ";$dir" }
    } catch {
        Write-Host "Could not install transfusion: $_`nIt comes from $from`nRun the same line again when that address can be reached."
        return
    } finally { Remove-Item "$dir\new", "$dir\new.zip", "$dir\*.old" -Recurse -Force -ErrorAction SilentlyContinue }
    $lacks = 'vcruntime140.dll', 'vcruntime140_1.dll', 'msvcp140.dll' | Where-Object { -not (Test-Path "$env:SystemRoot\System32\$_") }
    if ($lacks) { Write-Host "It needs Microsoft's C++ runtime: winget install Microsoft.VCRedist.2015+.x64" }
    else {
        # without words it says how it is used, and answers 2
        $code = try { (Start-Process $exe -WorkingDirectory $dir -WindowStyle Hidden -Wait -PassThru).ExitCode } catch { "$_" }
        if ($code -ne 2) { Write-Host "$exe does not start here ($code). It needs Windows 10 or 11 and a processor with AVX2."; return }
    }
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Write-Host 'It needs git: winget install Git.Git, and then a new window.' }
    Write-Host "transfusion is in $dir. Begin a game: transfusion begin harbour"
}
