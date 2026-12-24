function Assert-AuditResult([string]$Name,[string]$Text,[int]$Code,[bool]$TimedOut) {
    if($TimedOut -or $Code -ne 0){throw "$Name timeout=$TimedOut exit=$Code"}
    $s=$Text.Replace([string][char]13,'')
    $s=$s -creplace '\x1b\[[0-9;]*m',''
    if($Name -eq 'core'){
        # Godot 4.7.2 emits paired diagnostics for two deliberate missing-image probes.
        foreach($method in 'rock_set','flat_rock'){
            $stack='\n +GDScript backtrace \(most recent call first\):\n +\[0\] _layer \(res://view/mountain_assets\.gd:\d+\)\n +\[1\] '+$method+' \(res://view/mountain_assets\.gd:\d+\)\n +\[2\] _test_mountain_engine \(res://tests/run_tests\.gd:\d+\)\n +\[3\] _init \(res://tests/run_tests\.gd:\d+\)'
            $pair="(?m)^ERROR: Error opening file '[^'\n]*/no_such_dir/rock_rust_fractured_pack_a\.png'\.\n +at: load_image \(core/io/image_loader\.cpp:\d+\)"+$stack+'\nERROR: Failed to load image\. Error 7\n +at: load_from_file \(core/io/image\.cpp:\d+\)'+$stack+'$'
            $s=([regex]$pair).Replace($s,'',1)
        }
    }
    if($s -match '(?im)\bERROR\s*:|^ *(?:FAIL(?:ED)?\b|PAUSE DIFF\b|FATAL\b)|shader compilation failed|crash handler|assertion failed'){
        throw "$Name diagnostic: $($Matches[0])"
    }
    $need=@()
    switch -Exact ($Name) {
        'import-main'    {$need='^\[ DONE \] loading_editor_layout\s*$'}
        'import-classic' {$need='^\[ DONE \] loading_editor_layout\s*$'}
        {$_ -in 'core','giva','rain'} {
            $min=@{core=1574;giva=959;rain=60}
            $summary=if($Name -eq 'rain'){'^RAIN89 checks=(\d+) failures=(\d+)$'}else{'^Пройдено: (\d+), провалено: (\d+)$'}
            $rows=[regex]::Matches($s,'(?m)'+$summary)
            if($rows.Count -ne 1 -or [int]$rows[0].Groups[1].Value -lt $min[$Name] -or [int]$rows[0].Groups[2].Value -ne 0){
                throw "$Name missing or failed summary (minimum $($min[$Name]))"
            }
        }
        'town' {
            $need=@('^CHECK start 12$','^CHECK cut 0$','^CHECK rebuild ','^PREVIEW .+ homes=[1-9]\d* cells=[1-9]\d*$','^CHECK second ','^CHECK restored ','^CHECK DONE12 \{.+\}$')
        }
        {$_ -in 'coast-write','coast-read'} {
            $flag=if($Name -eq 'coast-read'){'true'}else{'false'}
            if($Name -eq 'coast-write'){$need+='^SAVE '}
            $need+='^RESTORE '
            if([regex]::Matches($s,'(?m)^EXACT\b').Count -ne 10 -or [regex]::Matches($s,'(?m)^COAST 89 VERIFIED\b').Count -ne 1){throw "$Name invalid coast counts"}
            foreach($i in 0..9){$need+="^EXACT $i true$"}
            $need+='^CHANGES new exclusion [1-9]\d* wet road cells [1-9]\d* fairway changes [1-9]\d* erosion samples [1-9]\d*$'
            $need+='^REROUTED around \(\d+, \d+\) to \(53\.5, 70\.5\)$'
            $need+="^COAST 89 VERIFIED $flag$"
        }
        default {throw "Unknown check $Name"}
    }
    $last=-1
    foreach($pattern in $need){
        $hits=[regex]::Matches($s,'(?m)'+$pattern)
        if($hits.Count -ne 1 -or $hits[0].Index -le $last){throw "$Name missing, duplicate or out of order: $pattern"}
        $last=$hits[0].Index
    }
}
