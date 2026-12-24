$ErrorActionPreference='Stop'
. "$PSScriptRoot\audit-verdict.ps1"
$script:checked=0
function Expect-Result([bool]$Expected,[string]$Name,[string]$Text,[int]$Code=0,[bool]$TimedOut=$false){
    $passed=$true
    try {Assert-AuditResult $Name $Text $Code $TimedOut}
    catch {$passed=$false}
    if($Expected -ne $passed){throw "Unexpected verdict #$($script:checked+1) $Name"}
    $script:checked++
}
$town=@"
CHECK start 12
CHECK cut 0
CHECK rebuild [(15, 20)]
PREVIEW (17, 14) homes=5 cells=56
CHECK second [(15, 20), (17, 14)]
CHECK restored [(17, 14), (15, 20)]
CHECK DONE12 { basin }
"@
Expect-Result $true town $town
Expect-Result $false town $town 1
Expect-Result $false town $town 0 $true
Expect-Result $false town ''
Expect-Result $false town ($town.Split('{' )[0])
Expect-Result $false town ($town.Replace('CHECK cut 0','CHECK cut 1'))
foreach($extra in 'SCRIPT ERROR: invalid value','ERROR: bad load','SHADER ERROR: compilation','PAUSE DIFF 1','FAIL check'){
    Expect-Result $false town ($town+"`n"+$extra)
}
$exact=(0..9|ForEach-Object {"EXACT $_ true"}) -join "`n"
$read="RESTORE state`n$exact`nCHANGES new exclusion 343 wet road cells 648 fairway changes 130 erosion samples 588`nREROUTED around (47, 70) to (53.5, 70.5)`nCOAST 89 VERIFIED true"
$write="SAVE state`n"+$read.Replace('VERIFIED true','VERIFIED false')
Expect-Result $true coast-read $read
Expect-Result $true coast-write $write
Expect-Result $false coast-read $write
Expect-Result $false coast-write $read
foreach($bad in 'EXACT 8 true','EXACT 9 false','','EXACT 19 true'){
    Expect-Result $false coast-read ($read.Replace('EXACT 9 true',$bad))
}
Expect-Result $false coast-read ($read.Replace('REROUTED','SKIPPED'))
Expect-Result $false coast-read ($read.Replace('fairway changes 130','fairway changes 0'))
Expect-Result $false coast-read ($read+"`nEXACT 0 true")
Expect-Result $false coast-read ($read.Replace('COAST 89 VERIFIED true',''))
$core='Пройдено: 1574, провалено: 0'
Expect-Result $true core $core
Expect-Result $false core ($core.Replace('1574','1566'))
Expect-Result $false core ($core.Replace(': 0',': 1'))
Expect-Result $false core ($core+"`nERROR: Failed to load image. Error 7")
Expect-Result $false core ("ERROR: Error opening file 'C:/no_such_dir/rock_rust_fractured_pack_a.png'.`n"+$core)
Expect-Result $false core ($core+"`n"+$core)
Expect-Result $true giva 'Пройдено: 959, провалено: 0'
Expect-Result $false giva 'Пройдено: 959, провалено: 1'
Expect-Result $true rain 'RAIN89 checks=60 failures=0'
Expect-Result $false rain 'RAIN89 checks=60 failures=1'
Expect-Result $false import-classic 'Godot Engine'
Expect-Result $true import-classic ("$([char]27)[92m[ DONE ]$([char]27)[39m loading_editor_layout")
$opening="ERROR: Error opening file 'C:/game/no_such_dir/rock_rust_fractured_pack_a.png'."
$trace=@"
   GDScript backtrace (most recent call first):
       [0] _layer (res://view/mountain_assets.gd:126)
       [1] rock_set (res://view/mountain_assets.gd:209)
       [2] _test_mountain_engine (res://tests/run_tests.gd:6614)
       [3] _init (res://tests/run_tests.gd:108)
"@
$pair=$opening+[Environment]::NewLine+'   at: load_image (core/io/image_loader.cpp:91)'+[Environment]::NewLine+$trace+[Environment]::NewLine+'ERROR: Failed to load image. Error 7'+[Environment]::NewLine+'   at: load_from_file (core/io/image.cpp:2787)'+[Environment]::NewLine+$trace+[Environment]::NewLine
Expect-Result $true core ($pair+$core)
Expect-Result $false core ($pair+$pair+$core)
Expect-Result $false core ($pair.Replace('no_such_dir','assets')+$core)
Expect-Result $false core ($pair.Replace('_test_mountain_engine','_test_other')+$core)
Expect-Result $false giva ($pair+'Пройдено: 959, провалено: 0')
Expect-Result $false town ($pair+$town)
Write-Output "PASS verdict checks=$script:checked"
