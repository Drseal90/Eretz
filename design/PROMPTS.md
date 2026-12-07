# Промпты для ChatGPT: картинки для карты

> Промпты для объёмной карты (листва, кора, холмы и горы, пустынные камни) — в
> отдельном файле `design/PROMPTS_3D.md`. Здесь — листы для прежней плоской карты.

Как пользоваться: открыть ChatGPT (создание картинок), приложить к сообщению макет
`design/maket_ekrana.jpg` и готовый лист маслин `assets/source/olive.png` — как
образцы стиля, вставить промпт целиком. Готовую картинку сохранить в папку
`assets/source/` под именем, указанным у промпта, и сказать ИИ «картинки готовы» —
он запустит подготовку (`tools/prepare_art.gd`), и они появятся на карте.

Что важно в любом листе (игра режет лист сама):
- несколько предметов **в один ряд**, между ними **пустые промежутки**;
- фон **прозрачный** (PNG), без земли на весь кадр, без рамок, подписей и теней на фоне;
- все предметы сняты **с одной точки**: сверху-сбоку, как на макете (изометрия,
  камера под углом около 30° к земле), свет **сверху-слева**;
- предметы целиком в кадре, не обрезаны, не касаются друг друга и краёв.

Если ChatGPT вернул картинку с белым или клетчатым фоном — ответить ему:
«Сделай фон по-настоящему прозрачным (alpha), PNG, ничего больше не меняй».

---

## 1. Кипарисы — файл `assets/source/cypress.png`

```
Create a single wide PNG sprite sheet with a fully transparent background (real alpha
channel, no checkerboard, no white, no backdrop, no frame, no text).

Content: FOUR separate Mediterranean cypress trees (Cupressus sempervirens) standing in
ONE horizontal row, evenly spaced, with clear empty transparent gaps between them (each
gap at least one fifth of a tree's width). The trees must not touch or overlap each other
or the image edges. Each tree is fully visible from the base of the trunk to the tip.

The four trees are variations of the same species:
1) tall, slender, perfectly columnar cypress;
2) slightly shorter and fuller cypress, a little wider in the lower third;
3) tall cypress with a slightly bent, wind-shaped tip and a small gap in the foliage;
4) a tight pair of two cypresses of different height growing from almost the same spot.

Look of each tree: dense dark green foliage (deep olive-green to bottle-green, darker
than an olive tree), built from many small vertical brush-like sprays, with visible
depth: warm sunlit highlights on the upper-left side, cool deep shadow on the lower-right
side. A short piece of grey-brown fibrous trunk is visible at the very bottom. Under each
trunk there is a SMALL flat oval patch of dry sandy earth with a few pebbles and a soft
contact shadow, no bigger than the tree's width. No other ground, no grass field, no
horizon, no sky.

Camera and light, identical for all four: classic isometric city-builder view, camera
looking down at about 30 degrees above the horizon (2:1 dimetric projection), orthographic,
no perspective distortion. Sunlight comes from the upper-left; the shaded side is the
lower-right. No cast shadow on the background.

Style: hand-painted 2D game art for a historical city-builder set in ancient Israel in
the Iron Age, in the manner of Anno 1503 and Caesar III sprites but with modern high
detail: rich painterly texture, crisp silhouette, warm Mediterranean light, natural muted
colors, no cartoon outlines, no cel shading, no photo, no 3D-render plastic look. It must
match the attached olive tree sheet in scale, light direction, level of detail and color
mood, and look at home on the attached game screenshot.

Technical: aspect ratio about 3:1 (for example 2172 x 724 px), trees take about 85% of
the image height, clean anti-aliased edges with NO colored halo, fringe or glow around
the silhouette (no yellow, red, white or black outline). Transparent PNG.
```

## 2. Полевые цветы — файл `assets/source/flowers.png`

```
Create a single wide PNG sprite sheet with a fully transparent background (real alpha
channel, no checkerboard, no white, no backdrop, no frame, no text).

Content: SIX separate small clumps of wildflowers of the Judean hills in ONE horizontal
row, evenly spaced, with clear empty transparent gaps between them. The clumps must not
touch each other or the image edges. Each clump is a low patch of plants seen from above
at an angle, about as wide as it is tall, sitting directly on transparent background
with only a tiny soft contact shadow under it.

The six clumps:
1) yellow crown daisies (Glebionis coronaria): many small bright yellow flowers on low
   green stems;
2) red crown anemones (Anemone coronaria, "kalanit"): five to seven scarlet flowers with
   dark centers among feathery leaves;
3) white chamomile-like daisies mixed with dry straw-colored grass;
4) purple-blue lupines (Lupinus pilosus): three or four short flower spikes with palmate
   leaves;
5) a mixed patch: yellow mustard flowers, a couple of red poppies, dry grass blades;
6) a dry, sun-bleached tuft of golden grass with a few tiny pale-pink flowers.

Look: small, delicate, natural; flowers are tiny dots and strokes of saturated color
against olive-green and straw-yellow leaves; every clump has warm highlights on the
upper-left and soft shadow on the lower-right. Low height: these are ground plants, not
bushes. No pots, no stones bigger than a pebble, no soil patch, no ground plane.

Camera and light, identical for all six: classic isometric city-builder view, camera
looking down at about 30 degrees above the horizon (2:1 dimetric projection),
orthographic. Sunlight from the upper-left.

Style: hand-painted 2D game art for a historical city-builder set in ancient Israel,
painterly and detailed, warm Mediterranean light, natural colors, no outlines, no cel
shading, no photo. Same light, palette and level of detail as the attached olive tree
sheet and the attached game screenshot, where such flowers dot the dry ground.

Technical: aspect ratio about 4:1 (for example 2400 x 600 px), each clump takes about
70% of the image height, clean anti-aliased edges with NO colored halo or fringe.
Transparent PNG.
```

## 3. Пучки сухой травы — файл `assets/source/tuft.png`

```
Create a single wide PNG sprite sheet with a fully transparent background (real alpha
channel, no checkerboard, no white, no backdrop, no frame, no text).

Content: SIX separate small tufts of dry Mediterranean grass and low thorny scrub in ONE
horizontal row, evenly spaced, with clear empty transparent gaps between them. Nothing
touches the image edges.

The six tufts:
1) a round tuft of golden-straw dry grass;
2) a wider, flatter tuft of pale green and yellow grass;
3) a small thorny burnet bush (Sarcopoterium spinosum): a low grey-green cushion;
4) dry grass with two or three seed heads;
5) a low clump of sage-green herbs with a few yellowed blades;
6) two tiny tufts close together with a couple of pebbles.

Look: low ground plants, wider than tall, fine individual blades visible, sun-bleached
straw-yellow, olive and sage-green tones; warm highlights on the upper-left, soft shadow
on the lower-right, a tiny soft contact shadow underneath. No soil patch, no ground plane.

Camera and light, identical for all six: isometric city-builder view, camera about 30
degrees above the horizon (2:1 dimetric projection), orthographic, sunlight from the
upper-left.

Style: hand-painted 2D game art for a historical city-builder set in ancient Israel,
painterly and detailed, warm light, natural muted colors, no outlines, no cel shading,
no photo. Must match the attached olive tree sheet and game screenshot.

Technical: aspect ratio about 4:1 (for example 2400 x 600 px), each tuft takes about 60%
of the image height, clean anti-aliased edges with NO colored halo or fringe.
Transparent PNG.
```

---

## Если картинка не подошла — что ответить ChatGPT

- Предметы слиплись: «Раздвинь предметы, между ними должны быть пустые прозрачные
  промежутки, предметы не касаются друг друга».
- Вид сбоку или строго сверху: «Камера как на приложенном макете: сверху-сбоку,
  около 30° над горизонтом, без перспективы».
- Вокруг предмета цветной ореол: «Убери цветной ореол и свечение по контуру, край
  чистый, фон прозрачный».
- Слишком мультяшно или «пластмассово»: «Сделай живописнее и спокойнее по цвету, как
  на приложенном листе маслин».
