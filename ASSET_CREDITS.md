## Capybara
Capybara by Animundo (animundo.app), CC BY 4.0.
- Model: https://animundo.app/animals/capybara/
- License: https://creativecommons.org/licenses/by/4.0/
- Local file: art/capybara.glb. Original rig, vertex colours, and animations. Both animals instance the original GLB with runtime scale, orientation and animation transitions.
- Noto Sans CJK TC is subset for the Traditional Chinese interface. See FontLicense.txt.

## Species market models (Phase 10)
- Quaternius, **Ultimate Animated Animal Pack** and **Ultimate Animated Dinosaur Pack**, CC0 1.0, commercial use and modification permitted, attribution not required. Original public packs: https://quaternius.com/packs/ultimateanimatedanimal.html and https://quaternius.com/packs/ultimateanimateddinosaurs.html ; license https://creativecommons.org/publicdomain/zero/1.0/ . GLB conversion mirror: https://github.com/trebeljahr/quaternius-showcase/tree/main/public/glb . Local files: art/species/{wolf,deer,fox,triceratops,apatosaurus,stegosaurus,trex,raptor,parasaurolophus}.glb. Runtime scale, rotation and animation aliases added.
- Animundo (animundo.app), CC BY 4.0, commercial use and modification permitted with attribution: https://animundo.app/animals/lion/ , https://animundo.app/animals/giraffe/ , https://animundo.app/animals/zebra/ . License: https://creativecommons.org/licenses/by/4.0/ . Local files art/species/{lion,giraffe,zebra}.glb; runtime scale, rotation and animation aliases added.
- Elephant, tiger, brachiosaurus, spinosaurus: original articulated provisional low-poly meshes and animation tracks generated in ParkAnimalModels.gd; no third-party model. Replace with consistent rigged assets in the art milestone.

## Phase 11 visual update
Original procedural geometry: ParkLandscape.gd (woods, shrubs, rocks, entrance, lamps), Habitat.gd (starter path/fence and visitors), ParkConstructionView.gd (batched curbs, fence slats, enclosure floor and boundary foliage), ParkGuests.gd and ParkStaff.gd (service buildings). No new third-party asset files. Market preview instances reuse the previously attributed species models.

## Phase 13A
- ParkHabitatArt.gd, art/biome.gdshader, art/skin.gdshader and the improved ParkAnimalModels.gd: original procedural meshes, shaders and animation work. Existing CC0/CC BY GLBs unchanged; four custom species remain original stylized models, not downloaded realistic replacements.
- ParkAudio.gd: original synthesized wind and chirp ambience (not recorded wildlife); generated locally at runtime, no third-party audio.

## Phase 13B
- ParkGuests.gd, Habitat.gd, ParkStaff.gd, ParkResearch.gd and ParkCrisis.gd: original procedural boardwalks, signs, building facade details and visitor limb motion. No new external models, textures, fonts or recordings. Existing animal credits remain unchanged.

## Phase 13C
- ParkGuide.gd: original onboarding and model viewer. Reuses existing animal meshes and animation aliases, no new third-party model.
- ParkExtraFont.gd: Noto Sans CJK TC Regular font subset for additional UI glyphs, from the system Noto CJK font under SIL Open Font License 1.1; see FontLicense.txt.

## Phase 14–15
- ParkTerrain.gd: original heightfield and sculpting; existing biome shaders reused.
- ParkAnimalMotion.gd: runtime aliases of existing licensed Animundo and Quaternius GLB animation clips, plus original derived head/neck tracks based on their rigs. ParkAnimalModels.gd adds original movement clips to the four procedural species. Original GLB files and license attribution retained. No new external models or audio.
- art/animal_shadow.gdshader: original procedural soft contact-shadow shader. ParkExtraFont.gd updated Noto Sans CJK TC subset under the same SIL OFL license.

## Phase 18
- ParkStaff.gd and ParkGuests.gd: original low-poly role uniforms, tools, litter, bins and procedural work motion; no external models, textures or recordings. ParkExtraFont.gd expands the existing SIL OFL Noto Sans CJK TC subset (FontLicense.txt).

- Phase 19: ecology and group behavior reuse existing animal models and original/derived animations; no new externally sourced assets. ParkExtraFont.gd adds glyphs from the same Noto Sans CJK TC Regular under SIL OFL 1.1. Ecological research references (not imported assets) are in ECOLOGY_SOURCES.md.

- Phase 20: reused existing animal models, original/derived animations and preview interface; no added external models. ParkExtraFont.gd includes additional UI glyphs from existing Noto Sans CJK TC Regular under SIL OFL 1.1.

- Phase 21: ParkSceneryModels.gd, ParkConstructionView.gd, ParkGuests.gd and ParkStaff.gd implement original procedural low-poly scenery/structures (46 placeable scenery entries including 7 existing); native Godot primitives and existing pond/biome shaders. No new external model, texture, script or third-party download. Existing licensed GLBs are unchanged. ParkExtraFont.gd adds 69 UI glyphs from Noto Sans CJK TC Regular under SIL OFL 1.1 (FontLicense.txt).

- Phase 22: ParkGuests.gd uses original procedural low-poly camera accessory, adult/child proportions, uniform color variants, viewing/service poses and existing themed guide sign geometry. No new external models, textures or audio. ParkExtraFont.gd extends the existing Noto Sans CJK TC Regular subset (SIL OFL 1.1; FontLicense.txt).

- Phase 22.5: original UI outlines, projected 3D label markers and onboarding text; no new external model, texture or audio. ParkExtraFont.gd adds 39 glyphs from existing Noto Sans CJK TC Regular (SIL OFL 1.1; FontLicense.txt).

- Phase 22.6: ParkUI.gd original SVG operation and catalog pictograms (including distinct 46 scenery silhouettes); shared on-demand rendered thumbnails reuse original existing procedural models. No new third-party images, models, scripts or textures; existing GLB credits remain. ParkExtraFont.gd adds 10 UI glyphs from existing Noto Sans CJK TC Regular (SIL OFL 1.1; FontLicense.txt).

- Phase 23: ParkFinance.gd uses existing original SVG pictograms and native Godot chart lines. ParkExtraFont.gd extends the existing Noto Sans CJK TC Regular subset by 54 UI glyphs, SIL OFL 1.1 (FontLicense.txt). No new third-party models, textures, scripts or font families.

## Phase 24 — 2026-12-14 | licensed rigged species expansion
- Gobkit / Alsomind Tech Co., Ltd.: [free assets](https://gobkit.com/freebies), [public manifest](https://gobkit.com/api/free), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) (commercial use, modification and redistribution permitted). Animundo: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) (commercial use, modification and redistribution with attribution permitted). Each original GLB is retained byte-for-byte; runtime scale, orientation, shared animation aliases and derived bone tracks are project modifications. The orthographic atlas art/species_atlas.png is derived from the attributed model geometry and vertex/texture colors, with original brachiosaurus silhouette. Noto Sans CJK TC subset updated under existing FontLicense.txt. No external images or scripts executed.
- Native Gobkit idle/walk; run is an accelerated walk variant, eat/drink/rest/alert/social/forage are derived head/neck rotations based on idle, not attack/death. Animundo native idle/walk/run/eat/sleep (rest alias); drink/alert/social/forage derived. Ostrich fly clip is not used. Existing brachiosaurus procedural model remains. Wallow is original geometry + existing pond shader.

| Local filepath | Author / license | Original page and exact GLB link | SHA-256 | Bytes / triangles / materials / skin joints |
|---|---|---|---|---|
| art/species/rhino.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal/Rhino.glb) | `967f1c942b13c8f94fcd71af790d0a924c116dedebd56353dc58db58365fd0d8` | 103776 / 464 / 1 / 16 |
| art/species/elephant.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal006/Elephant.glb) | `ab6303c398e9bfcf5d247aec008c307d67398dca86362ac3db6d63a78940a19c` | 97360 / 528 / 1 / 16 |
| art/species/dingo.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal007/Dingo.glb) | `75e8bfe22ecffe2a96dc032b6fa15b57a07c777826b5c6e939f649643e9046ce` | 93868 / 414 / 1 / 16 |
| art/species/tasmanian_devil.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal007/TasmanianDevil.glb) | `e02ec4e264812692c86528cb36e1d6c2fbb3447aefea184b279f834f40f1b67a` | 100388 / 606 / 1 / 16 |
| art/species/tiger.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal008/Tiger.glb) | `1d6920ffae3cc64a655f41bdeaa9a978532e32018f02abc2a9d051dd6d548976` | 106812 / 778 / 1 / 16 |
| art/species/wild_boar.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/animal012/WildBoar.glb) | `a2bf485c651904604b1f1763b8d0eaa3e41f03879f0c887ae52915641961879e` | 93308 / 542 / 1 / 16 |
| art/species/ankylosaurus.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/dino/Ankylosaurus.glb) | `059594fe1de5de85994f26eae880609d6f09dcebe6da167a27d0424b8c14e8d5` | 159460 / 624 / 1 / 16 |
| art/species/carnotaurus.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/dino/Carnotaurus.glb) | `8fddffecd818618dadf2fb1b0022be882aaf56a9392ff19d19d70ce8d44e3047` | 161068 / 656 / 1 / 16 |
| art/species/oviraptor.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/dino/Oviraptor.glb) | `34486b4df19e4baf867d8d78cda3bf998cec2668ae10ee1c9137ad6c7354bbaf` | 186820 / 1058 / 1 / 16 |
| art/species/pachycephalosaurus.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/dino/Pachycephalosaurus.glb) | `48878df21e8738082021aeacf55d11ee80a53aa6fa49ebdba6589cc7dc1ef516` | 158684 / 600 / 1 / 16 |
| art/species/spinosaurus.glb | Gobkit / Alsomind Tech Co., Ltd. / CC0 1.0 | [page](https://gobkit.com/freebies), [GLB](https://gobkit.com/freebies/dino/Spinosaurus.glb) | `5b9aca43758ff93d0bd4075ff8a2b1c5721fa1809a4817351f2935adcd9f196a` | 158340 / 612 / 1 / 16 |
| art/species/hippo.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/hippo/), [GLB](https://animundo.app/animals/hippo/hippo.glb) | `f02c61827c5f38bd0eef4dfb4f162ee83c70451e0ce0b68144d8aab0738717ba` | 94248 / 1500 / 1 / 11 |
| art/species/jaguar.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/jaguar/), [GLB](https://animundo.app/animals/jaguar/jaguar.glb) | `91e1f803c6b425f219f6deadd8898221e7c8379f1d29937ec4bf1df2ff5216fd` | 107844 / 1400 / 1 / 12 |
| art/species/tapir.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/tapir/), [GLB](https://animundo.app/animals/tapir/tapir.glb) | `caf2c51a18375675c4e8324137dfc2684ce6e6049de2ac5141f174c673afe031` | 87376 / 1200 / 1 / 12 |
| art/species/moose.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/moose/), [GLB](https://animundo.app/animals/moose/moose.glb) | `05fb52e5e2bcca5d462aa3731ca9c71b1a43191f7d01083e1fa4b182b184ccfe` | 98384 / 1498 / 1 / 12 |
| art/species/wildebeest.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/wildebeest/), [GLB](https://animundo.app/animals/wildebeest/wildebeest.glb) | `3b1b7b71f75fc61748e08d70fd085ded20c615b8243b4838c026e8c65a8f2d30` | 108304 / 1500 / 1 / 12 |
| art/species/impala.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/impala/), [GLB](https://animundo.app/animals/impala/impala.glb) | `6cfbcb3c35c2b238185904dde84753a300b145e4a6f583e0e63a66e69dc52d86` | 92332 / 1112 / 1 / 12 |
| art/species/warthog.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/warthog/), [GLB](https://animundo.app/animals/warthog/warthog.glb) | `07148b27538a29431297add1d5aca55957a1597d503c641c5e81a4c2daf18cbb` | 71940 / 800 / 1 / 11 |
| art/species/leopard.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/leopard/), [GLB](https://animundo.app/animals/leopard/leopard.glb) | `093f19659cd2e0df589e7ed1425c9cd788ec72cb9a07d3afae724d2e6f762477` | 105968 / 1400 / 1 / 12 |
| art/species/hyena.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/hyena/), [GLB](https://animundo.app/animals/hyena/hyena.glb) | `1a40005ae2d988cbe920624403ce3bdc453fe4ceecdda7adc4e80a7615bbe5bc` | 106468 / 1499 / 1 / 12 |
| art/species/ostrich.glb | Animundo / CC BY 4.0 | [page](https://animundo.app/animals/ostrich/), [GLB](https://animundo.app/animals/ostrich/ostrich.glb) | `fc3edfb0f4f35b930cb949f39d7c917d457a593888e071cada44675ef5e216b8` | 68232 / 1000 / 1 / 8 |

Total: 21 unique GLBs, 2,360,980 bytes, 19,791 source triangles and 21 material slots across the library, not simultaneous scene totals. The model atlas is 63,193 bytes; no persistent per-card renderer.

## Phase 24.1｜物種補完、原創骨架模型與樹棲系統（2026-12-14）
- 本階段六個 GLB 和五件樹棲設施的3D模型、圖示與縮圖為本專案原創，沒有第三方美術檔案納入。Blender Python 自行產生獨立低多邊形網格、蒙皮、骨架和九種動畫（idle/walk/run/eat/drink/rest/alert/social/forage），不使用商業遊戲拆包。生成程式 tools/generate_species_models.py；實際 GLB 統計 tools/species_model_stats.json。
- 素材檢索：Gobkit free manifest 有 CC0 無尾熊（原包僅 idle/walk/attack/dead，未採用）；其他目標未找到適用骨架。Mint 候選多為高面數靜態模型，未採用；Quaternius 現有包未有對應素材，新來源請求未成功；Sketchfab 商業遊戲拆包候選排除；GitHub 搜尋未確認適合且授權明確的完整骨架。無外部下載素材納入本次版本。

| GLB | 三角面 | 材質槽／實際材質 | 骨骼 | Bytes |
|---|---:|---:|---:|---:|
| koala | 1160 | 6/5 | 16 | 243936 |
| allosaurus | 966 | 6/5 | 19 | 269328 |
| dilophosaurus | 986 | 6/5 | 19 | 271340 |
| iguanodon | 966 | 6/5 | 19 | 269328 |
| gallimimus | 934 | 6/4 | 19 | 265496 |
| brachiosaurus | 934 | 6/4 | 19 | 265552 |

合計 5,946 triangles / 1,584,980 bytes；所有動畫來自本次原創骨架。腕龍原暫用程序模型正式替換。Noto Sans CJK TC 字集新增缺字，授權沿用 FontLicense.txt。
