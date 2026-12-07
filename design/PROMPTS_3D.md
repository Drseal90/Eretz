# Промпты для ChatGPT: природа объёмной карты

Листва, кора, формы деревьев, холмы и горы, пустынные камни. Составлено 2026-12-08
по слову руководителя.

## Как это устроено — коротко

ChatGPT рисует **картинки**, а не объёмные модели. Поэтому работа делится так:

- **ChatGPT** даёт картинки: веточки с листьями, кору, поверхность камня и образцы
  вида («вот так должно выглядеть»).
- **ИИ проекта** по этим картинкам делает модели: натягивает кору на стволы, сажает
  веточки на ветки, выращивает кроны по образцу, перестраивает склоны холмов и лепит
  камни. Шелест листвы и покачивание деревьев на ветру — тоже работа ИИ проекта, от
  ChatGPT для этого ничего не нужно.

Если у вас ChatGPT (или другая программа) умеет выдавать настоящие файлы моделей
(`.glb`, `.obj`, `.fbx`) — присылайте и их, возьму.

## Как пользоваться

1. Каждый набор — **отдельный новый чат** в ChatGPT (создание картинок). К первому
   сообщению каждого чата **приложите образец стиля** `design/stil_obrazec.jpg` —
   по нему ChatGPT держит единый стиль игры (правила стиля — `design/STYLE.md`).
2. В наборах 1, 2, 4Б и 5В сначала вставляется блок **«Правила»** — один раз. ChatGPT
   отвечает «Ready». Потом вставляете **по одной строке** из списка — на каждую он
   рисует одну картинку.
3. Если после нескольких картинок ChatGPT начал забывать правила (появился фон, тени,
   подписи) — вставьте блок «Правила» ещё раз и продолжайте со следующей строки.
4. Готовые картинки складывайте в папку `assets/from_chatgpt/priroda/`.
   **Имена менять не нужно** — ИИ проекта сам посмотрит каждую и разберёт, что где.
5. Присылать можно частями: ИИ начнёт вставлять готовое, не дожидаясь остального.
   Скажите «картинки готовы» (или «готова листва»).

Всего 35 картинок. Порядок по важности: листва (13) → холмы и горы (5) → камни (5) →
кора (10) → формы сосны и тамариска (2).

Если фон вышел белым или в клетку, ответьте ChatGPT:
«Make the background truly transparent (alpha channel), PNG, change nothing else».

---

## Набор 1. Листва — 13 картинок

Что получится: вместо нынешних размытых «клубов» на каждой ветке будут сидеть чёткие
веточки с настоящими листьями этой породы — вчетверо резче нынешних.

### Правила (вставить один раз)

```
We are making a series of texture images for a 3D game. The attached picture is the
STYLE REFERENCE of the whole game: take its painting manner and palette, not its
content. I send the rules once (this message), then one plant per message. For each plant generate ONE image that follows
ALL the rules below. Do not ask questions. Never put any text into the images.

WHAT THE GAME IS. A historical city-builder about ancient Israel in the Iron Age (the
hill country of Judea and Benjamin, dry Mediterranean climate). The map is true 3D and
is seen from above at an angle. Trees are real 3D models: trunk, boughs and twigs are
geometry. The foliage is made of hundreds of small flat "leaf cards": each card is a
rectangle that carries ONE picture of a leafy sprig and is pinned to the end of a twig
by the bottom of the picture. The wind in the game bends the trunk, swings the boughs
and makes every card tremble and turn around its base, so the foliage rustles. Your
images are the pictures for those cards.

IMAGE FORMAT. Square, 1024 x 1024 px, PNG with a real transparent background (alpha
channel; no white, no grey, no checkerboard, no backdrop, no frame, no labels, no
numbers). Think of the square as an invisible 2 x 2 grid of four equal quarters. In
EACH quarter there is ONE sprig (a small leafy branch tip) of the named plant - four
different sprigs of the same plant:
- top-left quarter: a full, dense sprig;
- top-right quarter: a lighter sprig with fewer leaves and a different outline;
- bottom-left quarter: an asymmetric sprig bent a little to one side;
- bottom-right quarter: a short young shoot with fresh growth.
Each sprig stays strictly inside its own quarter, with an empty transparent margin of
at least 40 px on every side. Sprigs never touch or overlap each other or the image
edges.

HOW EACH SPRIG IS DRAWN (every rule comes from how the game uses the picture):
1. Attachment point. The cut end of the twig sits exactly at the BOTTOM CENTRE of its
   quarter; the sprig grows UPWARD and fans out from there. The game pins the card to
   the tree by this point and swings it around it, so nothing may hang below it.
2. Flat front view. The sprig is laid flat and seen straight on, like a fresh botanical
   specimen on a light table: no perspective, no foreshortening, no blur. Most leaves
   show their full shape; a few overlap naturally.
3. No baked lighting. The game itself adds sun, shade, time of day and weather. So:
   soft, even, shadowless daylight; no cast shadows, no bright side and dark side, no
   glossy highlights, no drop shadow under the sprig. Only gentle natural colour
   variation between leaves (some a little lighter or yellower, one or two dry at the
   tip) and a visible midrib on larger leaves.
4. Hard clean silhouette. The game cuts the picture by transparency: every pixel is
   either leaf or nothing. Edges must be crisp. No soft haze, no glow, no
   semi-transparent fringe, no white or dark outline. Pixels at the very edge keep the
   colour of the leaf itself (no white halo).
5. Readable from far away. Trees are mostly seen from a distance, the whole tree the
   size of a coin on the screen. Draw the leaves a little larger, fewer and bolder than
   in a botanical plate. No detail thinner than about 6 px: needles and fine twigs are
   firm strokes, not hairs. Leaves and twig together fill about 55-65% of the quarter,
   in a compact rounded outline, not a long thin stick. Only a short piece of bare twig
   at the bottom (not more than a tenth of the sprig's height).
6. Natural colour. The real colours of the plant in early summer in a dry Mediterranean
   country: slightly dusty, muted, sun-faded greens. Not neon, not tropical, not dark
   northern-forest green. The twig is thin, woody, grey-brown.
7. Style. Hand-painted game art in the manner of the attached style picture: every
   leaf is a clear, slightly simplified shape painted with confident brushwork, with a
   botanically correct outline. Not a photo, no photographic noise, no gloss, no
   cartoon outlines, no cel shading. All images of the series must look like one set:
   the same size of sprig inside the quarter, the same light, the same level of detail.

Reply "Ready" and wait for the first plant.
```

### Строки пород (вставлять по одной)

```
Plant 1: OLIVE (Olea europaea). Narrow lance-shaped leathery leaves, 5-7 cm, in opposite pairs along thin grey twigs. Upper side grey-green; on each sprig two or three leaves are turned to show the silvery-white underside. No fruit, no flowers.
```

```
Plant 2: PALESTINE OAK (Quercus calliprinos, evergreen kermes-type oak). Small stiff oval leaves, 3-5 cm, with small spiny teeth along the margin, deep green above, paler below, in dense clusters on grey-brown twigs. One of the four sprigs carries two small acorns in scaly cups.
```

```
Plant 3: ALEPPO PINE (Pinus halepensis). A brush of slender needles in pairs, 6-10 cm long, light yellowish-green, radiating upward and outward from the end of a scaly brown twig. The needles are grouped into a full, readable brush and drawn as firm strokes. One of the four sprigs carries a small reddish-brown cone.
```

```
Plant 4: MEDITERRANEAN CYPRESS (Cupressus sempervirens). Dense upright sprays of tiny scale-like leaves that form branching, cord-like, slightly flattened fronds, all pointing upward; dark green. One of the four sprigs carries two small round grey-brown cones.
```

```
Plant 5: FIG (Ficus carica). Large rough leaves, 12-20 cm, deeply cut into 3-5 rounded lobes, mid green with pale veins, on long stalks. Only 3-5 leaves per sprig, on a thick pale-grey twig. One of the four sprigs carries one small green fig.
```

```
Plant 6: POMEGRANATE (Punica granatum). Small narrow-oblong leaves, 3-6 cm, fresh bright green, in opposite pairs and small bunches on thin reddish-brown twigs; the youngest leaves at the tip are bronze-red. No fruit and no flowers (fruits are separate 3D models in the game).
```

```
Plant 7: UMBRELLA THORN ACACIA (Vachellia tortilis). Tiny feathery twice-pinnate leaves: each leaf is a few pairs of small feathers made of minute oval leaflets, grey-green. The twig carries pairs of straight white thorns. Draw the leaflets as small firm ovals grouped into clear feather shapes, not as mist.
```

```
Plant 8: TAMARISK (Tamarix aphylla, the biblical "eshel"). Long, slender, jointed green branchlets like soft cords, no visible leaves, bluish grey-green. They rise from the twig and arch outward in a feathery plume, the tips drooping - but nothing hangs below the attachment point. Draw the branchlets as firm cords, not hairs.
```

```
Plant 9: DATE PALM (Phoenix dactylifera) - SPECIAL LAYOUT, different from the other plants. Image 1536 x 1024 px, transparent background. TWO whole palm fronds lying HORIZONTALLY: one in the upper half of the image, one in the lower half, each strictly inside its own half with a 40 px margin. The cut base of the stalk is at the middle of the LEFT side of its half, the tip points to the right. Each frond: a strong straight midrib with many narrow stiff leaflets on both sides, angled toward the tip, longest in the middle of the frond and shorter toward the base and the tip, a few short spines near the base; grey-green to blue-green. Upper frond: fresh and full. Lower frond: older, a little sparser, some leaflet tips yellowed. All the other rules (flat front view, no baked light, crisp edge, bold shapes) still apply.
```

```
Plant 10: THREE-LOBED SAGE (Salvia fruticosa). Soft felted oval leaves, 3-5 cm, wrinkled surface, pale grey-green, in opposite pairs on whitish woolly stems. No flowers.
```

```
Plant 11: THORNY BURNET (Sarcopoterium spinosum), a low thorny cushion shrub. Each sprig is a small tangle of thin branching twigs that end in forked thorns, with tiny feather-like leaves along them; olive-green to yellowish-brown, partly dry. A few tiny reddish berry-like fruits. Twigs and thorns are firm strokes.
```

```
Plant 12: WHITE BROOM (Retama raetam), an almost leafless desert shrub. A sheaf of long, slender, straight, rush-like twigs growing upward, silvery grey-green, the tips slightly drooping. On one of the four sprigs there are small white pea-like flowers along the twigs.
```

```
Plant 13: OLEANDER (Nerium oleander). Long narrow leathery leaves, 10-15 cm, dark green with a distinct pale midrib, in whorls of three on green stems. Two of the four sprigs carry a small cluster of pink five-petalled flowers at the tip; the other two have leaves only.
```

---

## Набор 2. Кора — 10 картинок

Что получится: стволы и сучья перестанут быть «крашеными» — на них ляжет настоящая
кора своей породы. Игра оборачивает картинку вокруг ствола и повторяет её вверх,
поэтому картинка должна стыковаться сама с собой без шва.

### Правила (вставить один раз)

```
New series for a 3D game: BARK textures for tree models. The attached picture is the
STYLE REFERENCE of the whole game: take its painting manner and palette, not its
content. I send the rules once (this message), then one tree per message. For each tree generate ONE image that follows ALL
the rules. Do not ask questions. Never put any text into the images.

HOW THE GAME USES THE PICTURE. The game is a historical city-builder about ancient
Israel (dry Mediterranean hills), seen from above at an angle. Trees are real 3D
models. Your picture is wrapped around the trunk and the boughs like a label around a
bottle and repeated many times up the trunk. The vertical direction of the picture is
the direction along the trunk (up).

RULES:
1. Square, 1024 x 1024 px, fully opaque. The whole frame is filled with bark from edge
   to edge. No background, no outline of a trunk, no frame, no vignette, no labels.
2. Seamless tile in BOTH directions: the left edge continues into the right edge and
   the top edge into the bottom edge with no visible seam. Nothing may stand out when
   the picture is repeated: no single big knot, no unique scar, no branch stub, no spot
   that is clearly darker or lighter than the rest. The pattern is spread evenly.
3. Flat front view of the bark surface, as if it were peeled off and laid flat: no
   curvature of the trunk, no darker sides, no perspective.
4. No baked light. Even, shadowless overcast light. Cracks are darker only because they
   are deep; no directional shadows, no highlights, no wet shine. The game lights the
   tree itself.
5. Scale and boldness. The square shows a patch of trunk about 50 cm wide and 50 cm
   high. Trees are mostly seen from far away, so the main furrows and plates must be
   large and readable: about 6-10 main ridges across the width, not hundreds of thin
   lines. Fine detail inside them is welcome but low in contrast.
6. Colour. Natural, dry, slightly dusty and sun-bleached. Medium brightness (never
   close to black), moderate contrast. Dry climate: no moss and no green patches; a few
   pale grey lichen specks are allowed.
7. Style. A hand-painted game texture in the manner of the attached style picture:
   the bark pattern is true to the species, but painted with confident brushwork in
   large calm patches of colour. Not a photo, no photographic noise, no gloss. All
   images of the series must match each other in scale, light and level of detail.

Reply "Ready" and wait for the first tree.
```

### Строки пород (вставлять по одной)

```
Bark 1: OLD OLIVE TREE. Grey to grey-brown, deeply gnarled: thick rope-like ridges that run mostly upward and twist around each other, knobbly, with irregular furrows.
```

```
Bark 2: PALESTINE OAK (Quercus calliprinos). Dark grey-brown, hard, cracked into small blocky, roughly rectangular plates with shallow fissures between them.
```

```
Bark 3: ALEPPO PINE (Pinus halepensis). Thick reddish-brown to orange-brown scaly plates separated by deep grey furrows; the plates flake in layers.
```

```
Bark 4: MEDITERRANEAN CYPRESS. Grey-brown, thin and fibrous: long narrow vertical stringy strips, shallow furrows, a few strips slightly peeling.
```

```
Bark 5: FIG TREE. Smooth, pale silvery-grey, almost without furrows: fine horizontal wrinkles, tiny dots (lenticels), faint darker vertical streaks.
```

```
Bark 6: POMEGRANATE. Thin grey-tan bark; older parts flake off in small thin scales showing slightly reddish bark beneath.
```

```
Bark 7: UMBRELLA THORN ACACIA. Dark reddish-brown to grey-brown, rough and corky, with deep irregular vertical fissures.
```

```
Bark 8: TAMARISK (Tamarix aphylla). Reddish-brown weathering to grey, deeply furrowed into long interlacing ridges, rough.
```

```
Bark 9: DATE PALM TRUNK. Not bark: the trunk is covered with the stumps of old leaf bases. Regular rows of overlapping diamond-shaped woody stubs in a spiral lattice, grey-brown, with coarse brown fibres between them. About 5 stubs across the width of the picture. The lattice must tile seamlessly in both directions.
```

```
Bark 10: THIN WOODY STEMS OF DESERT SHRUBS (sage, broom, oleander). Fine, light grey-brown bark with delicate vertical stripes and a few small nodes; simple and calm.
```

---

## Набор 3. Формы сосны и тамариска — 2 картинки

Что получится: это не текстуры, а **образцы формы**. По ним ИИ проекта вырастит в
питомнике (Blender) сосну и тамариск с природными стволами и кронами. Каждая картинка —
отдельный промпт целиком.

### Сосна

```
Reference sheet for a 3D artist (not a texture). I need to see the natural FORM of a
tree so that 3D models can be grown to match it. Draw the ALEPPO PINE (Pinus
halepensis) as it grows on the dry rocky hills of Judea.

Layout: landscape image, 1536 x 1024 px, plain flat light-grey background (#D9D9D9), no
landscape, no sky, no text, no labels, no frame. Two rows.
TOP ROW: four different individual trees in strict side view, orthographic (no
perspective), each whole from the ground line to the top, all at the same scale,
standing on the same baseline, evenly spaced, not touching.
BOTTOM ROW: the SAME four trees in the same positions and at the same scale, with all
needles removed: only trunk, boughs and branches, so it is clear how the trunk leans
and forks, where the boughs start, at what angles they go and how they end.
At the left end of each row: a simple dark-grey silhouette of a standing man 1.7 m tall,
for scale.

The four trees:
1) a young tree, about 6 m: open conical crown, branches almost to the ground;
2) a mature tree, about 11 m: slightly crooked trunk, bare for its lower half, rounded
   irregular crown;
3) an old wind-shaped tree, about 12 m: clearly leaning trunk, the crown pushed to one
   side, a few dead branch stubs low on the trunk;
4) an old broad tree, about 14 m: trunk bare for two thirds of its height, then long
   boughs that rise and spread into a wide, flat-topped, umbrella-like crown.

Character of the species: the crown is not a solid mass - it is broken into separate
cloud-like clumps of needles at the ends of the branches, with sky visible between
them. Foliage light yellowish-green. Bark reddish-brown and plated on the lower trunk,
smoother and greyer above. A few small cones.

Soft even light, realistic naturalistic illustration, botanically accurate.
```

### Тамариск

```
Reference sheet for a 3D artist (not a texture). I need to see the natural FORM of a
tree so that 3D models can be grown to match it. Draw the TAMARISK (Tamarix aphylla,
the biblical "eshel") as it grows in the desert wadis of the Negev and the Aravah.

Layout: landscape image, 1536 x 1024 px, plain flat light-grey background (#D9D9D9), no
landscape, no sky, no text, no labels, no frame. Two rows.
TOP ROW: four different individual trees in strict side view, orthographic (no
perspective), each whole from the ground line to the top, all at the same scale,
standing on the same baseline, evenly spaced, not touching.
BOTTOM ROW: the SAME four trees in the same positions and at the same scale, with all
green branchlets removed: only trunks, boughs and branches, so it is clear how the
trunks lean and fork, where the boughs start, at what angles they go and how they end.
At the left end of each row: a simple dark-grey silhouette of a standing man 1.7 m tall,
for scale.

The four trees:
1) a young tree, about 4 m: several thin stems from the base, loose feathery crown;
2) a mature tree, about 7 m: short thick trunk that forks low into 3-4 heavy boughs,
   wide rounded dense crown;
3) an old leaning tree, about 8 m: massive twisted trunk leaning to one side, crown
   irregular, heavy on the leaning side;
4) an old broad tree, about 9 m: two or three trunks from one base, very wide crown
   whose outer branches hang down almost to the ground.

Character of the species: long slender branchlets hang down in soft feathery plumes
(a weeping habit), bluish grey-green; the crown looks soft and hazy at the edge but
dense inside. Bark rough, reddish-brown to grey, deeply furrowed.

Soft even light, realistic naturalistic illustration, botanically accurate.
```

---

## Набор 4. Природные холмы и горы — 1 образец вида + 4 текстуры

Что получится: кирпичная кладка на уступах холма уйдёт. Каждый уступ станет природным
выходом известняка — неровным, местами осыпавшимся, с кустами. Горы станут выше и
живее: обрывы, пласты, осыпь у подножия.

Что останется как было: ярусы холма остаются ровными — на них строят дома, поля и
цистерны, это правила игры. Цвет земли (песок, трава) не меняется.

### 4А. Образец вида — 1 картинка

К сообщению **приложить три картинки**: два снимка из папки `design/obrazcy/` —
`holm_sejchas.jpg` и `gory_sejchas.jpg` (это нынешний вид игры) — и образец стиля
`design/stil_obrazec.jpg`.

```
Attached are two screenshots of my 3D city-builder game about ancient Israel in the
Iron Age (the hill country of Benjamin and Judea) and one STYLE picture (the painted
town by the sea): it is the style reference of the whole game - take its painting
manner and palette, not its content. I do not like how the hills and the
mountains look: (1) the steps of the hill are faced with a man-made yellow BRICK WALL -
it must disappear completely; (2) the mountains are low, flat, lumpy patches of rock.
Paint ONE concept image that shows how the same landscape should look with NATURAL
hills and mountains. The 3D terrain of the game will then be rebuilt to match your
picture, so follow the rules of the game world exactly.

RULES OF THE GAME WORLD (they must be visible in the picture):
1. Scale. The land is a grid of square cells, one cell is about 4 x 4 m. Do not draw
   the grid, but keep the scale: an olive tree is 1-1.5 cells high, an oak about 2
   cells, a cypress about 3 cells.
2. A hill is built of flat LEVELS, one above another (the plain is level 0, the hilltop
   is level 4). Every level is a wide, almost perfectly FLAT bench, tens of cells
   across: houses, fields and cisterns are built there. The benches must stay flat and
   usable. Do not turn the hill into a cone or a smooth dome.
3. Between two neighbouring levels there is a step about 1.6 m high (0.4 of a cell).
   Today it is the brick wall. In your picture every step is a NATURAL LIMESTONE LEDGE:
   a low broken scarp of pale layered limestone, the way natural rock terraces look on
   the hills around Jerusalem. Horizontal beds of rock crop out and are cracked into
   irregular blocks; in some places the ledge has collapsed into a short slope of
   rubble and earth; in some places it is overgrown with thorny cushion shrubs and dry
   grass. The line of the ledge wanders, bulges and has notches; its height varies by
   about a third. Absolutely NO bricks, NO masonry, NO courses, NO mortar, NO straight
   lines, NO man-made walls anywhere.
4. Here and there a ledge is interrupted by a natural RAMP of trampled earth 2-3 cells
   wide: that is where roads climb from one level to the next.
5. Mountains are a different thing: masses of bare rock that rise out of the plain,
   where nothing can be built. Height 2-6 cells (8-25 m). Pale grey-cream limestone
   with slightly tilted beds; cliff faces with horizontal layers and vertical cracks;
   narrow shelves with tufts of grass and small bushes; gullies cut by rain; a rounded
   weathered crest; an apron of fallen rubble (scree) at the foot that fades gradually
   into the sand - no hard line between rock and sand. A lone small outcrop is a low
   crag 1-2 cells high.
6. Colours. The ground is warm golden-ochre sandy soil with patches of dry yellow
   grass: between the colour of the screenshots (#BE9051) and the lighter creamy ochre
   of the style picture (#E7BB73). Rock is the same cream limestone as the buildings of
   the style picture: #FBE2BC in the sun, #EBC595 in half-shade, warm brown #BD986D in
   shade.
7. Vegetation is sparse, as in the screenshots: single olive trees, a small group of
   oaks, a cypress, low grey-green shrubs. No buildings, no people, no water, no roads
   except the earth ramps.

THE PICTURE. Landscape, 1536 x 1024 px. Left two thirds: a hill showing three flat
levels, that is, two natural ledges one above the other, with one earth ramp. Right
third: a mountain massif with a cliff, a gully and a scree apron, and one small
separate crag in front of it. Camera as in the screenshots: looking down at about 40
degrees, from far enough to see roughly 60 x 40 cells, no horizon, no sky, almost no
perspective. Sun from the upper left, late morning, clear soft shadows falling to the
lower right. Style: the landscape must look as if it belongs to the world of the STYLE
picture - the same hand-painted surfaces, the same warm palette, the same soft warm
shadows that are never black - but shown as a real 3D game with a freely rotating
camera, like Desperados III or Caesar IV. Not a photo, no photographic noise, no
plastic 3D-render look, no cartoon outlines. No text, no frame, no interface.
```

### 4Б. Текстуры камня — 4 картинки

Сначала — правила (один раз), потом по одной строке.

```
New series for the same game: seamless ROCK textures for the 3D terrain. The attached
picture is the STYLE REFERENCE of the whole game: take its painting manner and
palette, not its content. I send the rules once (this message), then one texture per
message. For each one generate ONE
image that follows ALL the rules. Do not ask questions. Never put text into the images.

RULES:
1. Square, 1024 x 1024 px, fully opaque, filled from edge to edge. No frame, no
   vignette, no labels.
2. Seamless tile in BOTH directions (left edge continues into right edge, top into
   bottom, no visible seam). Nothing may stand out when the picture is repeated many
   times: no single big crack, no unique boulder, no spot clearly darker or lighter
   than the rest.
3. Flat view exactly perpendicular to the surface, no perspective.
4. No baked light: even shadowless overcast light. Cracks and holes are darker only
   because they are deep. No directional shadows, no highlights. The game lights the
   terrain itself.
5. Nature only. Limestone of the Judean hills. No bricks, no masonry, no regular rows,
   no equal blocks, no tool marks.
6. Colour: the cream limestone of the buildings in the style picture - mostly #EBC595,
   lighter parts up to #FBE2BC, the darker parts warm brown #BD986D; dry and dusty, to
   sit well on golden-ochre sandy soil. No moss, no green, no cold grey.
7. The terrain is seen from far away: the main shapes (beds, blocks, cracks) must be
   large and readable; fine detail is welcome but low in contrast.
8. Style: a hand-painted game texture in the manner of the style picture - confident
   brushwork, large calm patches of colour, soft dark joints. Not a photo, no
   photographic noise, no gloss.

Reply "Ready" and wait for the first texture.
```

```
Rock 1: FACE OF A LOW NATURAL LEDGE, seen from the front. The square shows about 3 m of width and 3 m of height. Horizontal limestone beds 20-40 cm thick, broken by irregular vertical joints into blocks of very different sizes; edges rounded by weather; pockets of earth, small holes, a few dry roots and grass stalks. It must NOT look like a wall: no regular rows, no blocks of equal size, no mortar.
```

```
Rock 2: MOUNTAIN CLIFF FACE, seen from the front. The square shows about 8 x 8 m. Massive limestone in thick, slightly tilted beds; long vertical cracks; darker weathering streaks of grey and rust running downward; small recesses under overhanging beds.
```

```
Rock 3: WEATHERED ROCK SURFACE, seen straight from above. The square shows about 6 x 6 m. Bare karst limestone: rounded slabs with solution grooves and pits; the cracks between slabs are filled with reddish-brown earth and fine gravel; a few dry grass tufts in the cracks.
```

```
Rock 4: SCREE AT THE FOOT OF A ROCK, seen straight from above. The square shows about 4 x 4 m. Angular limestone rubble of mixed size, 5-40 cm, lying on and half buried in golden-ochre sandy soil (#BE9051): about 60% stones, 40% soil, spread evenly.
```

---

## Набор 5. Пустынные камни для Гивы — 1 образец вида + 1 лист форм + 3 текстуры

Что получится: по карте Гивы лягут камни, как в каменистой пустыне, — россыпи мелких,
отдельные крупные, редкие валуны. Формы камней ИИ проекта вылепит по листу форм,
поверхность возьмёт из текстур, а расставит так, как на образце вида.

### 5А. Образец вида — 1 картинка

К сообщению **приложить две картинки**: снимок `design/obrazcy/holm_sejchas.jpg` и
образец стиля `design/stil_obrazec.jpg`.

```
Attached are a screenshot of my 3D city-builder game about ancient Israel in the Iron
Age, the map "Giva" (Gibeah of Benjamin), and one STYLE picture (the painted town by
the sea): it is the style reference of the whole game - take its painting manner and
palette, not its content. In the screenshot the ground is bare sand. I want it strewn
with stones like a real stony desert - the Judean desert, the "hamada" of the Negev.
Paint ONE concept image of the same ground from the same camera, now with stones. The
stones will then be modelled in 3D and scattered across the map to match your picture,
so follow the rules exactly. (Ignore the yellow brick walls on the screenshot: draw the
steps of the hill as low natural limestone ledges.)

RULES:
1. Scale. One map cell is about 4 x 4 m; an olive tree is about 5 m high. Three classes
   of stones:
   - cobbles, 10-30 cm: very many; they lie in loose drifts and stripes, denser in
     shallow hollows and at the foot of the ledges, thin on open sand;
   - stones, 40-90 cm: a few per 10 x 10 cells, alone or in groups of 2-5 with cobbles
     around them;
   - boulders, 1.2-2.5 m: rare, about one per 15 x 15 cells; sometimes a cluster of 2-3,
     sometimes one split by a crack.
2. The stones lie naturally: half sunk into the sand, flat side down, lower and wider
   than tall. On one side of each larger stone there is a small drift of blown sand
   (the wind always blows from the same side); a thin dark contact shadow; here and
   there a tuft of dry grass or a thorny shrub growing against the shady side of a
   stone.
3. Kinds of rock: about 70% pale limestone - cream, light grey, beige, edges rounded by
   weather, pitted, some with rust-ochre stains; about 25% flint - smaller, angular,
   dark brown to almost black, with sharp broken edges; about 5% reddish-pink
   limestone.
4. Natural, uneven distribution: open areas of clean sand where a town could be built,
   stony fields, stripes of stones along the ledges and along a shallow dry gully. No
   regular pattern, no rows, no two stones alike.
5. Keep the ground exactly as in the screenshot: warm golden-ochre sand (about #BE9051)
   with wind ripples and patches of dry yellow grass; the same sparse trees.

THE PICTURE. Landscape, 1536 x 1024 px. The same camera as in the screenshot: looking
down at about 40 degrees, about 40 x 25 cells visible, no horizon, no sky, almost no
perspective. Sun from the upper left, soft clear shadows to the lower right. Style: the
ground and the stones must look as if they belong to the world of the STYLE picture -
hand-painted surfaces, warm palette, soft warm shadows that are never black - but
shown as a real 3D game with a freely rotating camera, like Desperados III or
Caesar IV. Not a photo, no photographic noise, no plastic 3D-render look. No
buildings, no people, no text, no frame, no interface.
```

### 5Б. Лист форм камней — 1 картинка

```
Reference sheet for a 3D artist (not a texture): natural desert stones of the Judean
desert, to be modelled in 3D.

Layout: landscape image, 1536 x 1024 px, plain flat light-grey background (#D9D9D9), no
ground, no text, no labels, no frame. Two rows of six.
TOP ROW: six different stones in strict side view, orthographic (no perspective),
resting on the same baseline, evenly spaced, not touching.
BOTTOM ROW: the SAME six stones in the same order, each seen straight from above.
At the left end of the top row: a simple dark-grey silhouette of a standing man 1.7 m
tall, for scale.

The six stones, left to right:
1) a limestone boulder 2 m long, low and rounded, with one deep crack;
2) a limestone boulder 1.5 m, blocky, with stepped layers on its side;
3) a flat limestone slab 90 cm wide and 25 cm thick;
4) a rounded, pitted limestone stone, 60 cm;
5) an angular dark flint nodule, 40 cm, with sharp broken faces and a pale crust;
6) a small heap of five or six cobbles, 10-25 cm, of mixed limestone and flint.

All stones are weathered and natural: wider than tall, no symmetry, no tool marks.
Pale cream-grey limestone with rust stains; dark brown flint. Soft even light with
only a faint contact shadow. Realistic naturalistic illustration.
```

### 5В. Поверхность камня — 3 картинки

Приложить образец стиля, вставить блок «Правила» из набора 4Б (тот же самый), потом по
одной строке:

```
Rock 5: SURFACE OF A WEATHERED LIMESTONE BOULDER, close view. The square shows about 1 x 1 m. Pale cream-grey limestone, pitted and slightly rough, with shallow solution hollows, a few hairline cracks, small rust-ochre stains and pale grey lichen specks.
```

```
Rock 6: SURFACE OF DESERT FLINT, close view. The square shows about 50 x 50 cm. Dark brown to almost black flint with a dull desert varnish, smooth shell-like chipped faces and patches of pale chalky crust. This one texture may be dark; no shine, no highlights.
```

```
Rock 7: SURFACE OF CRUSTED DESERT LIMESTONE, close view. The square shows about 1 x 1 m. Limestone covered with an ochre-brown to reddish weathered crust, grainy, with small pits and lighter chipped spots where the pale stone shows through.
```

---

## Если картинка не подошла — что ответить ChatGPT

- Фон белый или в клетку: «Make the background truly transparent (alpha channel), PNG,
  change nothing else».
- На веточках тени, блики или тёмная сторона: «Remove all shadows and highlights: flat,
  even, shadowless light. Change nothing else».
- Веточки слиплись или вылезли из своей четверти: «Each sprig must stay inside its own
  quarter with an empty margin; they must not touch».
- Листья слишком мелкие и тонкие: «Make the leaves larger, fewer and bolder; no detail
  thinner than 6 px».
- У коры или камня виден шов при повторе: «Make it a perfectly seamless tile in both
  directions; remove any feature that stands out when repeated».
- Уступ холма вышел похожим на стену: «It still looks man-made. Make it a natural
  broken limestone ledge: irregular blocks of different sizes, no rows, no mortar».
- На картинке появились надписи или цифры: «Remove all text and numbers».
