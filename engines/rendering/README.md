# Rendering / Style / RTX

**Состояние:** текущий OpenGL, альтернативные режимы и RTX worker; Dual Style и Mega Geometry как развитие.

**Фактические пути в базе 116 (после целостного переноса):**
- `game/rtx/`
- `game/view/live_rt.gd`
- `game/view/rtx.gd`
- `game/view/terrain_rays.gd`
- `game/view/look.gd`
- `game/view/land3d.gd`
- `game/znakomstvo_vulkan.bat`

**Граница:** Classic/Realistic, renderer, материалы, качество, освещение. Backend выбирается при запуске; стиль не изменяет мир.

**Следующий этап:** закрепить матрицу режимов, затем отдельная проверка RTX Mega Geometry; не считать её реализованной
