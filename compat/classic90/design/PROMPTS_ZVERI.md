# Промпты для ChatGPT: звери, птицы и насекомые

Составлено 2026-12-08 по слову руководителя: «Пришли мне промпты для создания моделей
животных» и «Пришли промпты для создания этих зверей и птиц» (горные козлы, лисы,
шакалы, цапли, куропатки). Кто как себя ведёт и кто годится в пищу — `design/ZVERI.md`.

**Обновлено 2026-12-10** под единый стиль природы: образцы стиля теперь —
`design/ref-grass.png` (трава) и `design/ref-sand-water.png` (песок и вода); добавлен
набор 6 (мелкая живность у земли). Кто к какой группе относится:

| Группа | Строки |
|---|---|
| Животные | 6–11, 15–17, 20–29 |
| Птицы | 1–3, 12–14, 18–19 |
| Насекомые и мелочь | 4–5, 30–31 |

## Как это устроено — коротко

Как и с деревьями: ChatGPT рисует **картинки**, а не объёмные модели.

- **ChatGPT** даёт на каждого зверя один лист: вид сбоку, вид сверху, вид спереди и
  второй облик (самка, детёныш или зверь на ходу).
- **ИИ проекта** по листу лепит модель и раскрашивает её по этой же картинке: бок
  зверя с листа ложится на бока модели, вид сверху — на спину. Ноги, шея и крылья
  двигаются в игре сами — от ChatGPT для этого ничего не нужно.

Сейчас звери в игре слеплены программой из простых тел, без картинок. С листами
получатся настоящие модели с расписной шкурой — как стало с деревьями.

Если у вас есть программа, которая выдаёт настоящие файлы моделей (`.glb`, `.obj`,
`.fbx`), — в конце файла есть отдельный раздел для неё.

## Как пользоваться

1. Каждый набор — **отдельный новый чат** в ChatGPT (создание картинок). К первому
   сообщению **приложите два образца стиля**: `design/ref-grass.png` и
   `design/ref-sand-water.png`.
2. Вставьте блок **«Правила»** — один раз. ChatGPT ответит «Ready». Потом вставляйте
   **по одной строке** — на каждую он рисует одну картинку.
3. Если ChatGPT начал забывать правила (появился фон, тень, подписи) — вставьте блок
   «Правила» ещё раз и продолжайте со следующей строки.
4. Готовые картинки складывайте в папку `assets/from_chatgpt/zveri/`. **Имена менять
   не нужно** — ИИ проекта сам разберёт, что где.
5. Присылать можно частями. Скажите «звери готовы» (или «готов набор 1»).

| Набор | Кто | Картинок | Зачем |
|---|---|---|---|
| 1 | Те, кто уже есть на карте | 8 | Заменить нынешние простые фигурки |
| 2 | Горный козёл, лиса, шакал, цапля, куропатка | 6 | Вы просили |
| 3 | Дичь и вредители: лань, кабан, заяц, перепел, голубь | 5 | Предложение ИИ — по итогам изучения |
| 4 | Хищники: лев, медведь, волк, леопард, гиена | 5 | Предложение ИИ — по итогам изучения |
| 5 | Стадо: овца, коза, вол, осёл, собака | 5 | Предложение ИИ — главная животная пища |
| 6 | Мелкая живность у земли: жуки, муравьи, цикада, скорпион, кузнечик | 2 | Предложение ИИ — оживить траву и камни |

Всего 31 картинка. Порядок по важности: набор 1 → набор 2 → остальные, когда решим,
что эти звери в игре нужны. Наборы 3–5 можно не рисовать, пока нет решения.

Правила одни на все наборы: в каждом новом чате вставляйте один и тот же блок.

---

## Правила (вставить один раз в начале каждого чата)

```
We are making a series of reference-and-texture sheets of animals for a 3D game. The two
attached pictures (grass; sand with water) are the STYLE REFERENCE of the whole game:
take their painting manner and palette, not their content. Every animal must look as if
it was painted by the same artist and could stand on that grass and that sand. I send the rules once (this message), then one animal per
message. For each animal generate ONE image that follows ALL the rules below. Do not
ask questions. Never put any text into the images.

WHAT THE GAME IS. A historical city-builder about ancient Israel in the Iron Age (the
hill country of Judea, dry Mediterranean climate). The map is true 3D and is seen from
above at an angle, with a camera that rotates all around. Animals are small real 3D
models. A 3D artist will build each model from your sheet and will also paint the model
with it: the side view is projected onto the flanks, the top view onto the back. So the
views must match each other exactly and must be clean enough to be used as a texture.

IMAGE FORMAT. Landscape, 1536 x 1024 px, PNG with a real transparent background (alpha
channel; no white, no grey, no checkerboard, no ground, no grass, no backdrop, no
frame, no labels, no numbers, no arrows). Think of the image as an invisible 2 x 2 grid
of four equal quarters. All four drawings show THE SAME individual animal at THE SAME
scale, with the same colours and markings:
- top-left quarter: SIDE VIEW. The animal stands still, seen exactly from its left
  side, head pointing to the RIGHT.
- top-right quarter: TOP VIEW. The same animal seen straight from above, head pointing
  to the RIGHT. For BIRDS and INSECTS: in flight, wings fully spread and flat, perfectly
  symmetric.
- bottom-left quarter: FRONT VIEW. The same animal seen exactly from the front,
  standing, symmetric.
- bottom-right quarter: SECOND FORM, named in the message (a female, a young one, or
  the same animal in motion), in side view, head pointing to the RIGHT.
Each drawing stays strictly inside its own quarter with an empty transparent margin of
at least 40 px on every side. Drawings never touch each other or the image edges.

HOW EACH VIEW IS DRAWN (every rule comes from how the game uses the picture):
1. Orthographic. No perspective and no foreshortening in any view: a technical
   three-view drawing, like a blueprint of the animal. No three-quarter views.
2. Neutral standing pose in the side view: back level, head held naturally, mouth
   closed, tail hanging naturally. ALL FOUR legs are fully visible and do not overlap:
   the two near legs slightly apart from the two far legs, hooves or paws on one
   straight horizontal baseline. Ears and horns do not hide each other.
3. No baked lighting. The game itself adds sun and shade. So: flat, even, shadowless
   light; no cast shadow, no contact shadow under the feet, no bright side and dark
   side, no glossy highlights, no rim light. Only the animal's own colours and
   markings.
4. Hard clean silhouette. Every pixel is either animal or nothing. Crisp edges; no
   haze, no glow, no semi-transparent fringe, no white or dark outline, no loose hairs
   sticking out. Pixels at the edge keep the colour of the animal itself (no white
   halo).
5. Readable from far away. On screen the animal is the size of a fingernail. Paint fur
   and feathers as broad clear patches of colour with a few confident strokes, not as
   thousands of individual hairs. Markings a little bolder than in life. No detail
   thinner than about 6 px.
6. True to nature. Correct anatomy and natural proportions of the real species, as in
   a good field guide: adult, healthy, lean wild animal of a dry country. Not a
   cartoon: no big eyes, no smile, no cute or human expression, no exaggerated head.
7. Natural colour. The real colours of the species, slightly sun-faded and dusty, in harmony with the palette of the style pictures: warm sand and ochre, creamy
   limestone, fresh green with a warm yellow-olive tint. Moderate saturation, soft
   contrast, no cold grey. No pure white and no pure
   black: the lightest parts are cream, the darkest are deep warm brown.
8. Style. Semi-realistic hand-painted game art in the manner of the attached style
   pictures: real texture (fur, feathers, scales) but clean and readable, clear shapes. Not a photo, no photographic noise,
   no gloss, no plastic 3D-render look, no cartoon outlines, no cel shading. All sheets
   of the series must look like one set: the same layout, the same light, the same
   level of detail.

Reply "Ready" and wait for the first animal.
```

---

## Набор 1. Те, кто уже есть на карте — 8 картинок

Что получится: нынешние фигурки из простых тел станут узнаваемыми зверями и птицами.

```
Animal 1: GRIFFON VULTURE (Gyps fulvus), the great soaring bird of the Judean cliffs. Wingspan 2.5 m. Very long broad wings with deeply "fingered" tips, short square tail, small head on a long bare neck. Body and front part of the wings pale sandy-buff; flight feathers and tail dark brown; head and neck covered with cream down, with a pale ruff at the base of the neck. Top view: soaring, wings spread flat and slightly swept forward. Side and front views: standing on the ground with folded wings. Second form: side view in flight, wings held level.
```

```
Animal 2: HOUSE SPARROW (Passer domesticus), male. Length 15 cm. Stocky small bird with a short thick bill. Grey crown, chestnut-brown nape, pale grey cheeks, black bib on the throat, back streaked chestnut and dark brown, one pale wing bar, pale grey-buff underparts. Top view: in flight, short rounded wings spread. Second form: the female, side view - plain sandy-brown, pale stripe behind the eye, no black bib.
```

```
Animal 3: WHITE STORK (Ciconia ciconia). Stands 1.1 m tall, wingspan 2 m. Cream-white body, neck and head; black flight feathers; long straight red bill; long thin red legs. Top view: in flight, broad wings spread flat with "fingered" black tips, neck stretched straight forward, legs stretched straight back beyond the tail. Second form: side view in flight, wings raised.
```

```
Animal 4: FOUR BUTTERFLIES OF ISRAEL on one sheet. Exception to the layout: each quarter holds ONE butterfly species seen straight from above, wings fully spread and flat, perfectly symmetric, head pointing UP, body in the centre of the quarter. Top-left: SWALLOWTAIL (Papilio machaon) - pale yellow with black veins and borders, a row of blue spots and one red spot on each hindwing, short tails. Top-right: PLAIN TIGER (Danaus chrysippus) - warm orange with black wing tips carrying a band of white spots. Bottom-left: LARGE WHITE (Pieris brassicae) - cream-white with dark grey tips on the forewings and two dark spots. Bottom-right: COMMON BLUE (Polyommatus icarus) - clear sky-blue with a thin dark edge and a pale fringe. Draw the wings large and the bodies thin; wing patterns bold and simple.
```

```
Animal 5: THREE INSECTS on one sheet. Exception to the layout: top-left quarter - SCARLET DRAGONFLY (Crocothemis erythraea) seen straight from above, four wings spread flat, head pointing UP: bright red flattened body, clear wings with fine dark veins and an amber patch at the base. Top-right quarter - HONEY BEE (Apis mellifera) seen straight from above, wings spread, head pointing UP: brown-and-amber banded body, short clear wings. Bottom-left quarter - the same honey bee in side view, head to the right. Bottom-right quarter - DESERT LOCUST (Schistocerca gregaria) in side view, head to the right, wings folded: sandy-yellow body with dark brown blotches on the wings, long strong hind legs.
```

```
Animal 6: STARRED AGAMA lizard (Stellagama stellio), the common rock lizard of Israel. Length 30 cm with the tail. Flattened body, large triangular head, rough spiny scales, strong legs with long toes held out to the sides, thick tail ringed with spiny whorls. Grey-brown with a row of pale yellowish diamond-shaped blotches along the back and dark bands on the tail. The side view shows the lizard resting flat on its belly. Second form: side view of the same lizard basking with the front of the body pushed up on straight forelegs and the head raised.
```

```
Animal 7: ROCK HYRAX (Procavia capensis). Length 50 cm, no visible tail. Compact rounded body like a large guinea pig, short sturdy legs, short neck, blunt muzzle, small rounded ears, dark eyes. Coarse brown-grey fur, slightly paler and more yellowish on the belly, one small pale spot in the middle of the back. Second form: side view of the same animal sitting hunched on its haunches, sunbathing, front feet on the ground.
```

```
Animal 8: MOUNTAIN GAZELLE (Gazella gazella), male. 65 cm at the shoulder. Slender and long-legged, long neck, short black tail. Back and outer legs sandy-fawn; belly and inner legs cream-white; a dark brown band along the flank between them; cream rump patch; a pale stripe from the eye to the nose with a darker stripe below it. Horns 25 cm, dark, ringed, rising up and curving slightly back with the tips turned a little inward. Second form: the female, side view - the same colours, smaller, with short thin straight horns.
```

---

## Набор 2. Горный козёл, лиса, шакал, цапля, куропатка — 6 картинок

Что получится: звери и птицы из списка идей, о которых вы просили. Белая цапля — от
ИИ, как предложение: серую у воды издали видно хуже, чем белую.

```
Animal 9: NUBIAN IBEX (Capra nubiana), adult male. 75 cm at the shoulder. Stocky wild goat with strong short legs. Light sandy-tan coat, paler cream belly, a dark stripe along the lower flank, bold dark-brown-and-cream markings on the front of the legs, dark brown beard under the chin. Huge horns, about 1 m long, sweeping up, back and down in a wide semicircle, with strong knobby ridges on the front edge. Second form: the female, side view - smaller, the same colours, no beard, thin short horns curving slightly back.
```

```
Animal 10: RED FOX of the Levant (Vulpes vulpes palaestina), the small pale fox of dry country. 38 cm at the shoulder. Slender, long-legged, narrow pointed muzzle, large upright ears with dark brown backs, long bushy tail with a cream tip. Coat pale sandy-rufous with a greyer back, cream throat and belly, darker brown "stockings" on the lower legs. Second form: the same fox trotting, side view, tail held straight out behind.
```

```
Animal 11: GOLDEN JACKAL (Canis aureus). 45 cm at the shoulder - larger and stockier than a fox, smaller and lighter than a wolf. Pointed muzzle, upright ears a little shorter than a fox's, bushy tail reaching only to the hocks, with a dark tip. Coat golden-buff to tawny, with a grizzled dark saddle along the back, rufous legs and ears, cream throat and belly. Second form: the same jackal standing and howling, side view, muzzle raised to the sky.
```

```
Animal 12: GREY HERON (Ardea cinerea). Stands 95 cm tall, wingspan 1.8 m. Tall wading bird with a long neck held in an S, a long dagger-shaped yellow bill and long thin yellowish-brown legs. Blue-grey back and wings, darker slate flight feathers, cream-white head and neck with a dark stripe above the eye ending in a thin crest, and a line of dark streaks down the front of the neck. Top view: in flight, broad arched wings spread, neck folded back so the head rests between the shoulders, legs stretched straight back. Second form: side view of the bird standing hunched, neck fully drawn in.
```

```
Animal 13: LITTLE EGRET (Egretta garzetta). Stands 60 cm tall, wingspan 95 cm. Slim, elegant small heron. Entirely cream-white plumage, thin black bill, long black legs with bright yellow feet, two thin long plumes at the back of the head. Top view: in flight, wings spread, neck folded back, legs stretched straight back with the yellow feet visible. Second form: side view of the bird wading, one leg lifted, neck stretched forward.
```

```
Animal 14: CHUKAR PARTRIDGE (Alectoris chukar). Length 34 cm. Plump round ground bird with a small head, short tail and short strong legs. Sandy grey-brown back, blue-grey breast, cream throat framed by a bold dark band that runs through the eye and down around the throat like a necklace, flanks with bold vertical bars of dark brown, chestnut and cream, buff belly, bright red bill and red legs. Top view: in flight, short rounded wings spread, chestnut outer tail feathers. Second form: side view of the same bird running, body low and stretched forward.
```

---

## Набор 3. Дичь и вредители — 5 картинок (предложение ИИ)

Что получится: звери, которых израильтяне чаще всего добывали (лань, перепел, голубь),
и те, кто вредил полям (кабан) или просто жил рядом (заяц). Рисовать, когда решим, что
охота в игре будет.

```
Animal 15: PERSIAN FALLOW DEER (Dama mesopotamica), adult stag in summer coat. 1 m at the shoulder. Graceful deer with a long neck and slender legs. Warm reddish-brown coat with rows of cream spots along the back and flanks, a line of spots merging into a pale stripe along the lower flank, cream belly, cream rump patch edged with dark brown, short tail. Antlers about 60 cm: a short brow tine close to the head, a flattened lower beam, and several short tines at the top. Second form: the doe, side view - smaller, the same spotted coat, no antlers.
```

```
Animal 16: WILD BOAR (Sus scrofa). 85 cm at the shoulder. Heavy forequarters and high shoulders, back sloping down to narrow hindquarters, long wedge-shaped head, small eyes, upright hairy ears, short curved tusks, thin tail with a tuft, short thin legs. Coarse bristly dark grey-brown coat, a ridge of longer bristles along the neck and back, paler grizzled cheeks. Second form: a piglet, side view - warm brown with cream stripes running along the body.
```

```
Animal 17: CAPE HARE (Lepus capensis). Length 45 cm. Lean, long-legged hare of open dry country. Very long upright ears with dark tips, large amber eyes set on the sides of the head, long hind legs, short tail dark above and cream below. Grizzled sandy-brown back, paler buff flanks, cream belly. Second form: side view of the same hare crouching low, ears laid flat along the back.
```

```
Animal 18: COMMON QUAIL (Coturnix coturnix). Length 17 cm. Tiny, round, almost tailless ground bird with a small head and short bill. Sandy-brown back streaked with dark brown and with long narrow cream streaks, cream stripe above the eye, buff breast, pale belly, pinkish-buff legs. Top view: in flight, narrow pointed wings spread. Second form: side view of the same bird crouching flat to the ground.
```

```
Animal 19: ROCK DOVE (Columba livia), the wild pigeon of cliffs. Length 32 cm. Blue-grey body, darker grey head, neck with a patch of muted green and purple, two bold dark bars across each pale grey wing, dark band at the end of the tail, reddish legs. Top view: in flight, pointed wings spread, the two dark wing bars and the dark tail band clearly visible. Second form: a EUROPEAN TURTLE DOVE (Streptopelia turtur), side view - smaller and slimmer, wings with a scaly pattern of dark centres and rufous edges, pinkish-buff breast, a small patch of dark and cream stripes on the side of the neck.
```

---

## Набор 4. Хищники — 5 картинок (предложение ИИ)

Что получится: те, от кого пастухи берегли стада. Рисовать, когда решим, что хищники в
игре будут.

```
Animal 20: ASIATIC LION (Panthera leo persica), adult male. 1 m at the shoulder. Powerful body, deep chest, long tail with a dark tuft, a fold of loose skin along the belly. Short tawny-sand coat, paler cream on the belly and inner legs. Mane shorter and thinner than an African lion's, so the ears stay visible: tawny around the face, darker brown on the neck and chest. Second form: the lioness, side view - the same colour, no mane, lighter build.
```

```
Animal 21: SYRIAN BROWN BEAR (Ursus arctos syriacus), the smallest and palest brown bear. 95 cm at the shoulder when on all fours. Heavy body, shoulder hump, broad head with a rather long pale muzzle, small rounded ears, very short tail, long pale claws. Fur light straw-brown to pale greyish-brown, darker brown on the legs. Second form: the same bear standing upright on its hind legs, side view.
```

```
Animal 22: ARABIAN WOLF (Canis lupus arabs), the small lean wolf of the Levant. 65 cm at the shoulder. Long thin legs, narrow chest, large upright ears, long muzzle, tail hanging low. Short thin coat: pale sandy-buff with a grizzled grey-brown back, cream muzzle, throat and belly, yellow-amber eyes. Second form: the same wolf loping, side view, head low and level with the back.
```

```
Animal 23: ARABIAN LEOPARD (Panthera pardus nimr), a small pale desert leopard. 60 cm at the shoulder. Long low muscular body, rather short strong legs, small rounded ears, very long thick tail curving up at the tip. Coat pale yellow-buff, deeper golden along the back, cream on the belly, covered with small widely spaced dark brown rosettes; solid dark spots on the head and legs. Second form: the same leopard stalking, side view, body low to the ground, head stretched forward.
```

```
Animal 24: STRIPED HYENA (Hyaena hyaena). 70 cm at the shoulder. Back sloping steeply from high shoulders down to low hindquarters, long front legs, thick neck, broad head with a dark muzzle, tall pointed ears, bushy tail. Long shaggy grey-buff coat with dark brown vertical stripes on the flanks and horizontal stripes on the legs, a dark patch on the throat, and a crest of longer hair along the neck and back. Second form: the same hyena with the crest along its back raised upright, side view.
```

---

## Набор 5. Стадо — 5 картинок (предложение ИИ)

Что получится: скот из ТЗ (овцы и козы, волы, ослы) и пастушья собака — главная
животная пища и главная добыча хищников. Рисовать, когда решим показывать стада на
пастбище зверями.

```
Animal 25: AWASSI FAT-TAILED SHEEP, the ancient sheep of the Levant, ram. 75 cm at the shoulder. Cream wool on the body, brown head and neck, brown lower legs, long drooping ears, convex "Roman" nose, a broad heavy fat tail hanging down to the hocks, thick horns curling in one spiral beside the head. Second form: the ewe, side view - smaller, the same colours and fat tail, no horns.
```

```
Animal 26: BLACK GOAT OF THE LEVANT (Syrian mountain goat type), adult nanny. 70 cm at the shoulder. Lean body covered with long shaggy dark brown-black hair, very long drooping ears, small beard, horns curving back and slightly outward, short upturned tail. Second form: a kid, side view - small, long-legged, dark brown with short hair.
```

```
Animal 27: IRON AGE OX of the Levant, a small local working bull. 1.2 m at the shoulder. Lean and muscular, small low hump-less shoulders, short horns curving forward, long tail with a tuft, loose skin under the neck. Short coat warm red-brown, darker on the neck and shoulders, paler muzzle and inner legs. Second form: the cow, side view - lighter build, shorter horns, small udder.
```

```
Animal 28: DONKEY of the ancient Near East. 1.1 m at the shoulder. Sturdy body, large head, very long upright ears, short upright dark mane, thin tail with a tuft, small hooves. Short grey-brown coat, a dark stripe along the spine crossed by a dark stripe over the shoulders, cream muzzle, cream rings around the eyes, cream belly and inner legs. Second form: the same donkey walking, side view, carrying two woven baskets slung over its back.
```

```
Animal 29: SHEPHERD DOG of the ancient Levant (Canaan dog type). 55 cm at the shoulder. Medium, lean, square-built, wedge-shaped head, upright ears, bushy tail curled over the back. Short dense sandy-cream coat, a little darker along the back, paler on the muzzle, chest and legs. Second form: the same dog lying down with its head raised, side view.
```

---

## Набор 6. Мелкая живность у земли — 2 картинки (предложение ИИ)

Что получится: жизнь в траве и на камнях вблизи — сейчас у земли только ящерицы.

```
Animal 30: FOUR SMALL GROUND CREATURES on one sheet. Exception to the layout: each quarter holds ONE creature seen straight from above, perfectly symmetric, head pointing UP, legs spread clearly, body in the centre of the quarter. Top-left: SACRED SCARAB beetle (Scarabaeus sacer) - broad matt black-brown body, toothed front edge of the head, strong toothed forelegs. Top-right: HARVESTER ANT (Messor) - large head, dark red-brown body with a darker abdomen, six long legs, bent antennae. Bottom-left: DARKLING BEETLE of the desert (Adesmia) - round matt dark brown body with rows of small bumps, long thin legs. Bottom-right: YELLOW SCORPION (Leiurus) - pale straw-yellow, slender pincers held forward, segmented tail laid straight back with a darker last segment. Shapes bold and simple.
```

```
Animal 31: THREE INSECTS OF THE GRASS on one sheet. Exception to the layout: top-left quarter - CICADA (Cicada orni) seen straight from above, head pointing UP, wings folded roof-like along the body: grey-brown mottled body, clear wings with dark veins and a few dark spots. Top-right quarter - the same cicada in side view, head to the right. Bottom-left quarter - GREEN BUSH-CRICKET (Tettigonia viridissima) in side view, head to the right: leaf-green body, very long thin antennae, long hind legs, wings folded along the back. Bottom-right quarter - PRAYING MANTIS (Mantis religiosa) in side view, head to the right: slender pale green body, triangular head, forelegs folded in front.
```

---

## Если картинка не подошла — что ответить ChatGPT

- Фон белый, серый или в клетку: «Make the background truly transparent (alpha
  channel), PNG, change nothing else».
- Под зверем тень или появилась земля: «Remove the ground and every shadow: flat,
  even, shadowless light, transparent background. Change nothing else».
- Зверь нарисован вполоборота: «All views must be strictly orthographic: exact side
  view, exact top view, exact front view. No three-quarter view, no perspective».
- Ноги слились, видно только две: «In the side view all four legs must be fully
  visible and must not overlap».
- Виды не совпадают (разный окрас, разный размер): «All four drawings must show the
  same individual at the same scale, with identical colours and markings».
- Птица сверху нарисована сидя: «In the top view the bird must be in flight, wings
  fully spread and flat, perfectly symmetric, seen straight from above».
- Зверь вышел мультяшным: «Too cartoonish. Natural proportions and anatomy of the real
  animal, as in a field guide: no big eyes, no smile, no oversized head».
- Шерсть прорисована по волоску: «Paint the fur as broad clear patches of colour, not
  individual hairs; no detail thinner than 6 px».
- Рисунки слиплись или вылезли из своей четверти: «Each drawing must stay inside its
  own quarter with an empty margin; they must not touch».
- На картинке появились надписи или стрелки: «Remove all text, numbers and arrows».

---

## Если есть программа, которая делает объёмные модели (предложение ИИ)

Есть программы, которые выдают файл модели по тексту или по картинке. ИИ проекта их
не проверял — что именно они умеют, нужно смотреть на месте. Если такая у вас есть:

- **По картинке.** Дайте ей лист зверя из наборов выше (лучше — только четверть с
  видом сбоку, вырезанную отдельно).
- **По тексту.** Возьмите строку зверя из наборов выше и добавьте перед ней:

```
Low-poly game-ready 3D model of an animal, hand-painted texture, for a strategy game
seen from above. Neutral standing pose, all four legs apart and straight, mouth
closed, tail hanging free and not touching the legs. One single mesh, about 2000-4000
triangles, one 1024 x 1024 colour texture, no shine, no baked shadows, no base, no
ground, no props. Real proportions of the species, not a cartoon. The animal:
```

- **Что прислать:** файл `.glb` (годятся также `.fbx` и `.obj` с картинкой), один
  зверь — один файл. Скелет и движения не нужны: ходить зверя научит ИИ проекта.
  Положить в `assets/from_chatgpt/zveri/`.
