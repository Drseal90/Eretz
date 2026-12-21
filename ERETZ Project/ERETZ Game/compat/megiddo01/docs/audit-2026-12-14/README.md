# Воспроизведение
Работать только с временными копиями без пользовательских сохранений. Для каждого коммита распаковать git archive в свою папку. В project.godot заменить имя ERETZ на ERETZ_AUDIT_b9c6936 для этапа 5 и ERETZ_CHECK14 для main. В каждой копии выполнить Godot_Console.exe --headless --path . --import. Копировать тестовые .gd в корень соответствующей копии. Все запуски из её корня.

В etap-5 b9c6936 выполнить Godot_Console.exe --headless --path . --script res://check14.gd -- --town --months=24
Затем вместо --town --months=24 по очереди передать --map=giva_relief, --map=megiddo, --map=etzion_gever и --sea-stand. Проверить имя и размер загруженной карты. Скрипт заменяет слот 1 тестового профиля. В checks.txt первый счётчик ошибок относится к классическому виду, второй к плоской карте. Смотреть строки CHECK, DIFF и DIVERGED, скрипт диагностический. Проверить наличие CHECK DONE.
Повторить после git apply ERETZ-14.patch в тестовой копии. Для штатной серии заменить check14.gd на tests/run_tests.gd и убрать аргументы после имени скрипта.

Для проверки форматов выполнить --script res://cross.gd сначала в main 9caf0a4. Скопировать созданный v8.json в etap-5, выполнить там cross.gd и передать полученный v7.json обратно в main. Повторить cross.gd в main.
Для проверки реальной карты в etap-5 выполнить --script res://coast.gd. Скопировать coast.json в корень тестовой main и выполнить там --script res://back.gd. Сравнить ground, cell_size и climate в coast.json и back.json. Имя карты хранится под ключом map.
