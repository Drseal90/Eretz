# LLVM-MinGW x64, Godot 4.7.2, Windows Vulkan loader
param([string]$Godot='C:\Godot\Godot_Console.exe',
    [string]$Dependencies="$PSScriptRoot\..\..\..\work\nature31",
    [string]$VC="",
    [string]$NGX="")
if (!$VC) {
    $VC=(Get-ChildItem "$Dependencies\crt" -Recurse -Filter libcmt.lib | Where-Object DirectoryName -like '*\lib\x64' | Select-Object -First 1).DirectoryName
}
if (!$NGX) { $NGX=Join-Path $Dependencies 'ngx\nvsdk_ngx_d.lib' }
if (!(Test-Path "$VC\libvcruntime.lib") -or !(Test-Path $NGX)) {throw "Pass -VC <VC lib x64 directory> and -NGX <nvsdk_ngx_d.lib>."}
$ErrorActionPreference='Stop'
$stage=Join-Path $PSScriptRoot '.build'
New-Item -ItemType Directory -Path $stage -Force | Out-Null
Push-Location $stage
try {
    gendef "$env:WINDIR\System32\vulkan-1.dll"
    if ($LASTEXITCODE) { throw "gendef failed" }
    dlltool -d vulkan-1.def -l libvulkan.a -m i386:x86-64
    if ($LASTEXITCODE) { throw "dlltool failed" }
    g++ -O2 -std=c++17 -static -I ../include ../bake.cpp libvulkan.a -o eretz-rt.exe
    if ($LASTEXITCODE) { throw "C++ build failed" }
    & $Godot --path "$PSScriptRoot\.." --rendering-method mobile --rendering-driver vulkan --windowed --resolution 320x200 --quit-after 3 --script res://rtx/compile.gd
    if ($LASTEXITCODE) { throw "Shader compilation failed" }
    foreach($dll in 'msvcp140','vcruntime140','vcruntime140_1'){
        gendef "$env:WINDIR\System32\$dll.dll"
        if ($LASTEXITCODE) {throw "gendef failed for $dll"}
        $name=if($dll -eq 'msvcp140'){'msvcprt'}else{$dll}
        dlltool -d "$dll.def" -l "lib$name.a" -m i386:x86-64
        if ($LASTEXITCODE) {throw "dlltool failed for $dll"}
    }
    # LLVM-MinGW supplies the Universal CRT and standard aliases.
    llvm-ar rc libOLDNAMES.a
    llvm-ar rc liblibucrt.a
    g++ -O3 -static -std=c++17 -I ../include ../live.cpp libvulkan.a "$NGX" -o eretz-live.exe -L . -lvcruntime140 -lvcruntime140_1 "$VC\libcmt.lib" "$VC\libvcruntime.lib" -lversion -lwintrust -lcrypt32 -ladvapi32 -lshell32 -lole32 -luuid
    if ($LASTEXITCODE) { throw "Live RT build failed" }
    & $Godot --path "$PSScriptRoot\.." --rendering-method mobile --rendering-driver vulkan --windowed --resolution 320x200 --quit-after 3 --script res://rtx/compile_live.gd
    if ($LASTEXITCODE) { throw "Live shader compilation failed" }
    Copy-Item eretz-live.exe "$PSScriptRoot\eretz-live.exe"
    Copy-Item eretz-rt.exe "$PSScriptRoot\eretz-rt.exe"
} finally {
    Pop-Location
}