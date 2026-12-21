Push-Location $PSScriptRoot
try {
    clang++ -std=c++17 -O3 -march=x86-64-v2 -static -shared bridge.cpp -o basin85.dll
    if ($LASTEXITCODE -ne 0) {throw "Build failed"}
} finally { Pop-Location }
