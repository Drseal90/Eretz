# Windows PowerShell 5.1 / PowerShell 7. Isolated game data, including the coast restart.
[CmdletBinding()]
param([ValidateSet('All','Graphics','Core','SelfTest')][string]$Suite='All',
      [string]$Godot='C:\Godot\Godot.exe', [switch]$Offscreen)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$classic=Join-Path $root 'compat\classic90'
$run=Join-Path ([IO.Path]::GetTempPath()) ('ERETZ-P004-'+[guid]::NewGuid().ToString('N'))
$utf8=New-Object Text.UTF8Encoding($false)
. "$PSScriptRoot\audit-verdict.ps1"

function Invoke-GodotTest([string]$Name,[string]$Project,[string]$Options,[int]$Seconds=300){
    $info=New-Object Diagnostics.ProcessStartInfo
    $info.FileName=$Godot
    $info.WorkingDirectory=$Project
    $info.Arguments='--path "' + $Project + '" ' + $Options
    $info.UseShellExecute=$false
    $info.CreateNoWindow=$true
    $info.RedirectStandardOutput=$true
    $info.RedirectStandardError=$true
    $info.StandardOutputEncoding=$utf8
    $info.StandardErrorEncoding=$utf8
    $info.EnvironmentVariables['APPDATA']="$run\profile"
    $info.EnvironmentVariables['LOCALAPPDATA']="$run\local"
    $info.EnvironmentVariables['ERETZ_TEST_ROOT']="$run\profile"
    $proc=[Diagnostics.Process]::Start($info)
    try {
        $stdout=$proc.StandardOutput.ReadToEndAsync()
        $stderr=$proc.StandardError.ReadToEndAsync()
        $timeout=-not $proc.WaitForExit($Seconds*1000)
        if($timeout){$proc.Kill();$proc.WaitForExit()}
        $text=$stdout.Result + [Environment]::NewLine + $stderr.Result
        [IO.File]::WriteAllText("$run\$Name.log",$text,$utf8)
        Add-Content "$run\results.txt" "$Name exit=$($proc.ExitCode) timeout=$timeout $Options" -Encoding UTF8
        Assert-AuditResult $Name $text $proc.ExitCode $timeout
        if($Name -eq 'coast-write'){
            $script:changes=[regex]::Match($text,'(?m)^CHANGES [^\r\n]+').Value
        }
        if($Name -eq 'coast-read' -and $script:changes -cne [regex]::Match($text,'(?m)^CHANGES [^\r\n]+').Value){
            throw 'Coast measurements differed after restart'
        }
        Write-Output "PASS $Name"
        Add-Content "$run\results.txt" "PASS $Name" -Encoding UTF8
    } finally {$proc.Dispose()}
}
try {
    if($Suite -eq 'SelfTest'){& "$PSScriptRoot\audit-negative.ps1";exit 0}
    foreach($dir in 'profile','local'){New-Item -ItemType Directory -Path "$run\$dir" -Force|Out-Null}
    Write-Output "Logs: $run"
    if($Suite -ne 'Core'){
        Invoke-GodotTest import-classic $classic '--headless --import'
        $gpu='--windowed --resolution 1600x900 --fixed-fps 24 --disable-vsync'
        if($Offscreen){$gpu+=' --position 4000,3000'}
        $scene='-- --sea-stand --nature --view --quarter --weather=calm'
        Invoke-GodotTest town $classic "$gpu --script res://tests/town90.gd --quit-after 600 $scene"
        $coast="$gpu --script res://tests/coast89.gd --quit-after 1900 $scene"
        Invoke-GodotTest coast-write $classic $coast
        Invoke-GodotTest coast-read $classic "$coast --read89"
    }
    if($Suite -ne 'Graphics'){
        Invoke-GodotTest import-main $root '--headless --import'
        Invoke-GodotTest core $root '--headless --script res://tests/run_tests.gd'
        Invoke-GodotTest giva $root '--headless --script res://giva8/tests/run_tests.gd'
        Invoke-GodotTest rain $root '--headless --script res://tests/rain89.gd'
    }
    Write-Output "PASS P0-04 $Suite"
    exit 0
} catch {
    [Console]::Error.WriteLine("FAIL P0-04 $($_.Exception.Message)")
    exit 1
}
