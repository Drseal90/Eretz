# Проверка выполняется в Git без изменения индекса и рабочих файлов.
# Код 1 у merge-tree означает наличие конфликтов, код 2 и выше — ошибку.
$ErrorActionPreference = 'Stop'
$target = '9caf0a46a5e9a237a516aa4ffb9ba0fcc513b791'
$base = 'd1ca7108df819095bf0cc5acf4e16452f0a34fc1'
$release = git rev-parse --verify HEAD
if ($LASTEXITCODE -ne 0) { throw 'Нет HEAD' }
$ancestor = git merge-base $release $target
if ($LASTEXITCODE -ne 0 -or $ancestor -ne $base) { throw 'Не совпадает общий предок. Нужна полная история Git.' }
$rows = @(Import-Csv (Join-Path $PSScriptRoot 'merge-inventory.csv') -Encoding utf8)
$names = @(git -c core.quotepath=false diff --name-only $base $target)
if ($LASTEXITCODE -ne 0 -or $rows.Count -ne 245 -or (Compare-Object $names $rows.path)) { throw 'Изменился состав main' }
$expected = @($rows | Where-Object status -eq 'Конфликт' | ForEach-Object path)
$result = @(git -c core.quotepath=false merge-tree --write-tree --name-only --no-messages $release $target)
if ($LASTEXITCODE -ne 1 -or $result.Count -lt 2) { throw 'Проверьте результат git merge-tree и версию Git' }
$conflicts = @($result | Select-Object -Skip 1)
if ($conflicts.Count -ne 24 -or (Compare-Object $conflicts $expected)) { throw 'Состав конфликтов изменился' }
Write-Output "Проверен снимок main $target. Подтверждены все 24 конфликта. Слияние не выполнено."
$conflicts
