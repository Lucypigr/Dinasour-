## Capybara
Capybara by Animundo (animundo.app), CC BY 4.0.
- Model: https://animundo.app/animals/capybara/
- License: https://creativecommons.org/licenses/by/4.0/
- Local file: art/capybara.glb. V2 development skin by the Pond Journal project. Replaced the mesh, colors, UVs and skin weights. Retained the Animundo skeleton, inverse bind matrices and animation tracks. Runtime rest gesture and coat shader are project additions.
- Rebuild from the V1.6 GLB (commit 1d89872) with Python 3 + NumPy via `python tools/remaster_capybara.py`, then `blender -b -t 2 --python tools/remaster_thumbnails.py` (4.3.2). Updates only tile 2 of the five species atlases. New geometry for woven rush beds in ParkBedding.gd is original to this project.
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

## Phase 24.2｜現生動物大型擴充（2026-12-14）
- Animundo 公開單件來源頁、實際下載連結及 CC BY 4.0 已逐件核對，七件學名與目標完全一致。作者 Animundo (animundo.app)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。GLB 原檔不修改；Godot 執行階段統一比例、動作別名及補製四種骨架動作（drink/alert/social/forage）；原生 eat/idle/run/sleep/walk。
- 其餘13件由本專案原創 Blender 網格、獨立輪廓、蒙皮、骨架、材質和九動畫；tools/generate_world_animals.py 沿用 tools/generate_species_models.py。tools/render_world_atlas.py 以實際最終 GLB 重新渲染20格，擴展共享 atlas 至512×512；未同時建立60個3D預覽。五件攀爬器及益智餵食箱、冷暖區的模型與圖示由本專案原創。
- Gobkit [公開 API](https://gobkit.com/api/free) 找到長鼻猴與幼年大猩猩候選，未採用（現有包照護動畫有限、幼獸不是成年模型），Quaternius 現有包及搜尋未取得符合需求的其他確切物種。沒有使用商業拆包或未授權素材。原貘來源 Animundo 明列 Tapirus terrestris，修正百科及自動生成的舊名，保留 tapir ID、原模型、血統、玩家自訂名稱與存檔。
- Noto Sans CJK TC 原字型授權沿用 FontLicense.txt，補足UI缺字。

| GLB | 來源 | triangles | 材質 | 骨骼 | bytes | SHA256 |
|---|---|---:|---:|---:|---:|---|
| art/species/giant_panda.glb | 原創 Blender | 1658 | 5 | 18 | 316920 | `556f76235e0c0227af00308d5b33d84169188ba5e3842118d34e5871390d0cd6` |
| art/species/red_panda.glb | 原創 Blender | 1694 | 6 | 18 | 318800 | `b343a1602b85d6ead8ff35d46ee44c4438dd57adffb3a5f293fa31a620f78a88` |
| art/species/snow_leopard.glb | 原創 Blender | 2478 | 5 | 18 | 393600 | `d526e741ab4dd5051c7a829d5dc294662511c7b9c5b2760aa5ea0a3c7e68cce8` |
| art/species/sun_bear.glb | 原創 Blender | 1278 | 5 | 18 | 282944 | `9ca5903aa67965824b47391731167e8cabf20898de897253966e20c836189097` |
| art/species/japanese_macaque.glb | 原創 Blender | 1306 | 5 | 18 | 285424 | `35b02f3322bd382443b813153c6fc1f854a62de60be6b22946b3705144549cdb` |
| art/species/bactrian_camel.glb | 原創 Blender | 1394 | 5 | 18 | 293052 | `daa53ca16d91c5e5becb6e5dc031bc211b019b0fb95fb82732603ea5ba0ac08d` |
| art/species/gorilla.glb | 原創 Blender | 1082 | 5 | 16 | 238436 | `c15777252716e9b14f29e9546a49f0e71f84fa825d22dbc1acda80aec0d4639c` |
| art/species/chimpanzee.glb | 原創 Blender | 1082 | 5 | 16 | 238204 | `fc2c2db2fe8084100233c6953c0f7110238b1c4f1a3f0a96135406a4c284ef9c` |
| art/species/orangutan.glb | 原創 Blender | 1234 | 5 | 16 | 252068 | `14b24adb7877c5a7c3b22da386e8fea3e9debb83a966866a2b75e6e9d1a02924` |
| art/species/ring_tailed_lemur.glb | 原創 Blender | 1306 | 5 | 18 | 285388 | `ce7d393a6ae732d5c8d9785208d9656218d68b7407c5fbc1e7abbdb799963339` |
| art/species/proboscis_monkey.glb | 原創 Blender | 1402 | 5 | 18 | 294016 | `95db6e9684fc4302f03f89d51b32596eaaa0d61f68bd2725c44a6945f9902493` |
| art/species/tufted_capuchin.glb | [Animundo CC BY 4.0](https://animundo.app/animals/tufted_capuchin/)；[GLB](https://animundo.app/animals/tufted_capuchin/tufted_capuchin.glb) | 1000 | 1 | 12 | 81180 | `584571160f77af75be7959ec200f2b8a2e4ee7e06176ec9553f79a5f73a6daab` |
| art/species/cheetah.glb | [Animundo CC BY 4.0](https://animundo.app/animals/cheetah/)；[GLB](https://animundo.app/animals/cheetah/cheetah.glb) | 1499 | 1 | 12 | 111532 | `b4dbde542491ac514ac3dd0e0a482b2a6a8f4943baf03184ab5fdc702a40fd3d` |
| art/species/cape_buffalo.glb | [Animundo CC BY 4.0](https://animundo.app/animals/cape_buffalo/)；[GLB](https://animundo.app/animals/cape_buffalo/cape_buffalo.glb) | 1500 | 1 | 11 | 95740 | `4302232b0baaec7bc65898d90e630fddf6ec96391034c507367781ad24398e19` |
| art/species/meerkat.glb | 原創 Blender | 1098 | 5 | 18 | 266516 | `51f067a8b3a8bcd8bc55b6d8f71dc7defe744489649e129085eabba59a5c2d99` |
| art/species/red_kangaroo.glb | 原創 Blender | 1008 | 5 | 18 | 259560 | `e5967bb6aea8a9ffd6ddd17fbfb8fbc64b7ae2de5ba47222581f330bf8e2ca0a` |
| art/species/tree_kangaroo.glb | [Animundo CC BY 4.0](https://animundo.app/animals/lumholtz_tree_kangaroo/)；[GLB](https://animundo.app/animals/lumholtz_tree_kangaroo/lumholtz_tree_kangaroo.glb) | 800 | 1 | 10 | 64556 | `42a531f02007f7cc7757829c1f86030fbad81904e11c6fa7b690ffdc53e22e4b` |
| art/species/eurasian_lynx.glb | [Animundo CC BY 4.0](https://animundo.app/animals/lynx/)；[GLB](https://animundo.app/animals/lynx/lynx.glb) | 1499 | 1 | 12 | 106712 | `d12c9462d94ab869cad1d6b0e85a0e37b28fddb4b51ea8ea8e881f4dc276f041` |
| art/species/cassowary.glb | [Animundo CC BY 4.0](https://animundo.app/animals/southern_cassowary/)；[GLB](https://animundo.app/animals/southern_cassowary/southern_cassowary.glb) | 1000 | 1 | 8 | 64472 | `4bbd61568d8c79404f851f299794f6013be06b12f480a84acfd16196504c6674` |
| art/species/thomson_gazelle.glb | [Animundo CC BY 4.0](https://animundo.app/animals/gazelle/)；[GLB](https://animundo.app/animals/gazelle/gazelle.glb) | 1500 | 1 | 12 | 122472 | `67920c1d0e23647ccb5e9cd8deb7eaca4d265c48f418d40898c6ba6f0f92b0c8` |

合計 26,818 triangles / 4,371,592 bytes。逐件原生動畫名與雜湊見 tools/world_model_stats.json。

## Phase 24.2.1｜環境與UI
- Kenney (www.kenney.nl) Nature Kit 2.1，CC0，來源 [OpenGameArt](https://opengameart.org/content/nature-kit)，[實際ZIP](https://opengameart.org/sites/default/files/Nature%20Kit%20%282.1%29.zip)。壓縮包 LICENSE 原文保留 art/world/LICENSE-nature.txt。36 個 GLB（共 4,787 三角形），逐件來源名稱、原檔和修整後 SHA256、bytes、材質數及壓縮包 SHA256：tools/world_art_manifest.json。只取指定檔案，檢查路徑穿越及大小，原始網格不變、降低金屬度及調色。ParkLandscape.gd 實際批次實例化樹木、岩石、地被、橋等；運行時以森林綠、木棕及石灰重新著色（未變更原始GLB幾何或雜湊）。
- Kenney UI Pack Adventure 1.1，CC0，[來源](https://opengameart.org/content/ui-pack-adventure)，[ZIP](https://opengameart.org/sites/default/files/kenney_ui-pack-adventure.zip)。保留 art/world/LICENSE-ui-pack-adventure.txt；使用 progress_green.png 及 minimap_arrow_a.png（ParkTheme.gd、ParkMiniMap.gd）。其餘 UI 原創 Theme 與原有原創圖示。
- City Kit Roads、Building Kit 候選包下載檢視授權但未採用；未將未使用素材加入專案。Platformer Kit 候選未納入。原創 ParkArchitecture.gd、入口、道路及環境細節；原有模型素材及授權完整保留。


## Phase 24.2.2｜正式第三方美術
- Kenney（CC0）：[Building Kit](https://opengameart.org/content/building-kit)、[Platformer Kit](https://opengameart.org/content/platformer-kit-remade)、[City Kit Roads](https://opengameart.org/content/city-kit-roads)、[Furniture Kit](https://kenney.nl/assets/furniture-kit)、[UI Pack Adventure](https://opengameart.org/content/ui-pack-adventure)、[UI Pack](https://kenney.nl/assets/ui-pack)、Nature Kit、Survival Kit、City Kit Suburban。各 ZIP 原始授權保留在 art/formal/licenses；模型縮放/合批及精簡貼圖，UI 九切片與色彩級聯，未執行任何素材腳本。
- Poly Haven（[CC0](https://polyhaven.com/license)）：實際擷取正式 API 的 diffuse 貼圖，驗證原始 md5/長度後轉 256px JPEG、降飽和度，分別用於草地、泥土、雨林、沙地、岩地、雪、落葉及四色道路。每件作者、原始 URL、SHA256 與實際引用見 tools/formal_art_manifest.json。
- 正式素材清單逐件列出來源、授權、使用程式與檔案大小；art/formal 不作未使用素材堆積。既有 Nature Kit world/ GLB 亦重新用於園內可建造造景。保持原有動物素材授權不變。
- 本次精選匯入60個來源模型（50 GLB、10 OBJ；22414三角形、88來源材質槽）、11個地表／道路貼圖、20個UI PNG及配套貼圖／縮圖；逐件資產清單121項（含依賴及預覽，不等同121種獨立遊戲物件）。正式遊戲實際接線與新舊截圖見 docs/FORMAL_ART_INTEGRATION.md。

## Phase 24.3 wetland animals and facilities (2026-12-15)
- Gobkit Freebies, CC0 1.0 (https://gobkit.com/freebies ; https://gobkit.com/api/free ; https://creativecommons.org/publicdomain/zero/1.0/). Download URLs returned by the live API: [RockhopperPenguin](https://gobkit.com/freebies/animal013/RockhopperPenguin.glb), [Beaver](https://gobkit.com/freebies/animal008/Beaver.glb). Source mesh, textures/materials, skeleton, idle and walk retained; Blender normalization fixes incompatible skin/mesh units, runtime upright rotation fixes axis convention. Attack/dead are not used for care. Canonical nine land and six aquatic clips are adapted/derived in ParkAnimalMotion.gd. Original and modified SHA256 plus sizes, material/triangle/bone counts and source animation names are recorded in `tools/wetland_model_stats.json`. Rejected flamingo and platypus candidates were not imported; no substituted species or commercial extraction.
- Original, individually modeled and skinned Blender GLBs: flamingo, eurasian_otter, platypus, nile_crocodile, american_alligator, green_anaconda, red_ear_slider, polar_bear. Fifteen authored loops per model; source rigs/geometry in `tools/generate_wetland_animals.py`, shared exporter `tools/generate_species_models.py`, original stats `tools/wetland_original_stats.json`. Original stylized low-poly designs, not photorealistic or copied. `art/wetland_atlas.png` is rendered from final species models; `tools/render_wetland_atlas.py` regenerates thumbnails.
- Wetland facilities reuse existing licensed Kenney Formal Art meshes (CC0, previously attributed above), with original geometry/transparent glass, filter/feeder indicators, platform arrangements and original lightweight ripple shader. No new facility downloads. Shared meshes/materials retain Phase 24.2.2 presentation. New Chinese glyph subset (ParkWetlandFont.gd) uses Noto Sans CJK TC under SIL OFL 1.1, see FontLicense.txt.

## Phase 24.4 birds, pterosaurs and aviaries (2026-12-15)
- Fifteen independently modeled, skinned original Blender GLBs; 24,364 triangles, 7,229,820 bytes in total, 247 actual authored animation instances (14 flying rigs and a flightless kiwi). The per-model SHA256, file size, bounds, triangles, joints, material slots, animation names and provenance are recorded in `tools/bird_model_stats.json`. Independent feather, beak, crest, tail and wing-membrane geometry; original stylized low-poly artwork. No commercial game assets, no duplicate species models, no external input geometry. The generated rigs include shoulder and articulated wing-tip bones, nine care animations, courtship and nest, and for flying animals takeoff, flap, glide, landing and perch. The kiwi has no flight clips. Generator: `tools/generate_bird_animals.py` and shared exporter `tools/generate_species_models.py`. Catalogue atlas is rendered from the actual 85 models; `tools/render_bird_atlas.py` documents the process.
- Candidate review: live [Gobkit Freebies API](https://gobkit.com/api/free) (CC0 per publisher) returned seven matching candidates, downloaded, hashed, inspected and rendered. [Animundo scarlet macaw](https://animundo.app/animals/scarlet_macaw/) (CC BY 4.0), exact linked GLB downloaded and rendered; eight-joint, 900-triangle source with six clips and single-joint wings. These candidate geometries did not meet the intended species-specific anatomy/articulation quality; none are redistributed. Exact URLs, SHA256, native clip names and rejection reasons: `tools/bird_asset_review.json`. All fifteen shipped species therefore use original individually authored meshes rather than unsuitable substitutions.
- Aviaries use reusable original frame, perforated mesh-panel shader, glass canopy, door/chamber and elevated pathway geometry. Seventeen placeable facilities reuse previously attributed Kenney CC0 formal meshes with original assembly and gameplay effects. No new third-party source files were copied; former Phase 24.2.2 and Phase 24.3 source licenses remain intact. New Chinese font glyphs are from Noto Sans CJK TC, SIL OFL 1.1 (FontLicense.txt).

## Phase 24.5 marine aquarium (2026-12-16)
- **Animundo** (https://animundo.app/animals/, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)): nine exact-species vertex-coloured/skinned original source GLBs: [blacktip reef shark](https://animundo.app/animals/reef_shark/), [scalloped hammerhead](https://animundo.app/animals/hammerhead/), [common bottlenose dolphin](https://animundo.app/animals/bottlenose_dolphin/), [dugong](https://animundo.app/animals/dugong/), [ringed seal](https://animundo.app/animals/ringed_seal/), [green sea turtle](https://animundo.app/animals/green_sea_turtle/), [blue tang](https://animundo.app/animals/blue_tang/), [lionfish](https://animundo.app/animals/lionfish/), [threadfin butterflyfish](https://animundo.app/animals/butterflyfish/). The original Phase 24.5 GLB bytes were unchanged. V2 replaces blue tang, lionfish and threadfin butterflyfish as recorded below. Runtime changes: model normalization, use vertex colours as albedo, loop and derived care/swim skeletal tracks in ParkAnimalMotion.gd. Attribution visible through the distributed credits. No unrelated clownfish substitution: the candidate was A. percula, not A. ocellaris.
- Eleven independent original Phase 24.5 Blender low-poly skinned meshes: whale_shark, reef_manta, california_sea_lion, sea_otter, hawksbill, ocellaris_clownfish, giant_pacific_octopus, moon_jelly, mosasaurus, plesiosaurus, ichthyosaurus. Generator: tools/generate_marine_animals.py and existing shared exporter; 17 authored clips per original. Stylized original geometry, not photorealistic reconstructions. Jelly bell, octopus arms, ray fins, seals/turtles and marine reptile profiles have separate rigs.
- All 20 GLBs: 28,926 source triangles, 181 bones, 240 source clip instances, 5,551,012 bytes, actual rendered atlas art/marine_atlas.png. Per-model provenance, SHA256, materials and native animation names: tools/marine_model_stats.json. Runtime 9 care + 8 marine clips per species; native and derived provenance distinguishable. Actual candidate downloads, SHA256, licence and acceptance/rejection: tools/marine_asset_review.json. Six Gobkit CC0 candidates checked from the live API (https://gobkit.com/api/free); none redistributed. Original and existing licensed Kenney CC0 meshes reused for aquarium scenery/fixtures, no new third-party facility downloads.
- Traditional Chinese glyph subset ParkMarineFont.gd: Noto Sans CJK TC, SIL OFL 1.1 (FontLicense.txt). Water/transparent partitions and lightweight MultiMesh components are original project code.

## Phase 27 V1.0 RC1
- 主畫面場景直接實例化原有 Habitat.gd、原有 Animundo 水豚模型及原創池畔景物；不新增外部圖片或概念圖。
- ParkAudio.gd 新事件提示音由程式原創合成，非動物真實錄音。原有物種模型、骨架、動畫及外部素材授權保持不變。
- ParkTitleFont.gd：Noto Sans CJK TC（SIL Open Font License，見 FontLicense.txt）現有字體的 35 個新介面字形子集。來源為系統 Noto Sans CJK Regular TC 字型，沒有引進其他字體家族。

## V1.1 熱帶雨林與兩棲爬蟲館（2026-12-16）

三個 Animundo 原始 GLB 依 CC BY 4.0 授權直接使用（保留原骨架、五段動畫；遊戲縮放與衍生動作不改原檔）。[授權](https://creativecommons.org/licenses/by/4.0/)。Gobkit 免費 API [清單](https://gobkit.com/api/free) 只匹配 GlassFrog、TortoiseBeetle 等非目標物種，未採用。七個其餘物種由本專案 Blender Python 原創生成獨立網格、骨架與動作；未借用商業遊戲或其他物種模型。

| 物種 | 作者／來源 | 三角面 | 骨骼 | 原生動畫 |
|---|---|---:|---:|---:|
| green_iguana | [Animundo — green iguana (CC BY 4.0)](https://animundo.app/animals/green_iguana/) | 522 | 9 | 5 |
| panther_chameleon | 池畔手記原創 Blender | 1644 | 21 | 14 |
| tokay_gecko | 池畔手記原創 Blender | 3206 | 19 | 14 |
| leopard_gecko | 池畔手記原創 Blender | 2558 | 19 | 14 |
| ball_python | 池畔手記原創 Blender | 2104 | 12 | 14 |
| green_tree_python | 池畔手記原創 Blender | 1240 | 12 | 14 |
| red_foot_tortoise | 池畔手記原創 Blender | 2260 | 15 | 14 |
| amazon_milk_frog | [Animundo — amazon milk frog (CC BY 4.0)](https://animundo.app/animals/amazon_milk_frog/) | 670 | 7 | 5 |
| white_lipped_tree_frog | [Animundo — white lipped tree frog (CC BY 4.0)](https://animundo.app/animals/white_lipped_tree_frog/) | 600 | 7 | 5 |
| dyeing_dart_frog | 池畔手記原創 Blender | 2694 | 15 | 14 |

原始 GLB SHA-256、尺寸、動畫名稱與來源： [tools/reptile_model_stats.json](tools/reptile_model_stats.json)。原創生成腳本：[tools/generate_reptile_animals.py](tools/generate_reptile_animals.py)；圖鑑以 GLB 實際渲染：[tools/render_reptile_atlas.py](tools/render_reptile_atlas.py)。
- Phase 28.1: original assistant layout and tutorial indicators reuse existing assets; ParkLessonFont.gd adds 28 glyphs from Noto Sans CJK TC Regular (SIL OFL 1.1; FontLicense.txt). No new third-party models, artwork, audio, or texture.

## Phase 30｜季節與氣候
- 新增既有 Noto Sans CJK TC Regular 缺字子集（ParkClimateFont.gd；SIL OFL 1.1，FontLicense.txt），未引進其他字型家族或外部美術素材。本次設備（加熱器、降溫器、防雨棚、保暖休息區、園區照明）使用專案原創 primitive 模型和共享色彩；圖示沿用既有圖示生成器。
- 季節地面、植栽染色、雨雪及落葉為原創 shader／有界 MultiMesh 表現，沿用既有合法材質與模型。既有授權不變。

## Phase 31 — authored gesture curves and skin fit (2026-12-18)
- Existing credited GLBs and their original licenses retained, including Animundo CC BY 4.0 and Quaternius CC0. No downloaded new assets, copied proprietary animations or meshes.
- Project-authored 48 multi-joint gesture curves on 15 existing rigs, generated with Blender 4.3.2 via tools/generate_phase31_actions.py; ParkAnimalActionData.gd + ParkAnimalExpression.gd combine those curves with the original base animation. Original underlying attribution/license remains applicable; these are derived motions, not independently authored replacement rigs or full-body clips.
- ParkModelFit.gd derives skin-aware fit corrections for 16 existing models; no modification of original GLB bytes. Same-stage real native rendered comparisons in docs/phase31. See PHASE31_VERIFICATION.md for counts and limitations.

## Phase 32 — advanced construction (2026-12-18)
- 32 modular building parts: 12 reuse existing credited Kenney prop models (CC0), one column adapts the credited Kenney Building Kit mesh, and 19 are original low-poly compositions constructed with Godot primitives in ParkBuildParts.gd, not newly downloaded or Blender-authored meshes. Roads, ramps, stairs, railings, waterfall, decorative pond and stream are original mesh compositions. Existing terrain materials and Poly Haven textures remain under their existing CC0 attribution.
- ParkBuildFont.gd: 22 additional glyphs subsetted from Noto Sans CJK TC Regular; SIL OFL 1.1, FontLicense.txt. No new third-party model, texture, or audio package.

## Phase 33 V1.6 public transport
- Original low-poly Godot procedural models and UI icons in `ParkTransportArt.gd`: locomotive, passenger carriage, safari vehicle, gondola, boat, track/road/cable, stations and dock. Shared primitive meshes/materials; no commercial game assets or new downloaded model packs.
- `ParkTransportFont.gd`: 13 missing Traditional Chinese glyphs from Noto Sans CJK TC, SIL OFL 1.1 (existing FontLicense.txt).

## 2026-12-26｜V2.0 remaster 開發分支

- 本專案原創 UI 九宮格 `art/formal/ui/journal_{panel,key,active,off}.svg` 及 `art/marsh.gdshader`、`art/ground_blend.gdshaderinc`。直接編寫 SVG 和 Godot shader，無外部圖像、付費工具或新字型。
- `ParkTitleGrove.gd` 用固定種子組合既有 Kenney Nature Kit CC0，取自 [Kenney Nature Kit](https://kenney.nl/assets/nature-kit)，見 `art/world/LICENSE-nature.txt`。沿用 tree_oak、tree_detailed_dark、plant_bushDetailed、rock_largeB、grass_leafsLarge、flower_yellowA，僅在首頁局部調色與 MultiMesh 分組。
- 海月水母沿用專案原創 Blender 骨架及動作。以 Blender 4.3.2 執行 `blender -b -t 2 --python-exit-code 1 --python tools/remaster_jelly.py`。修改傘體拓撲、權重、口腕、觸手及收縮，重建 moon_jelly.glb、海洋及爬蟲圖集中的對應索引、統計與 SHA256。來源為本庫 tools/generate_marine_animals.py、generate_species_models.py、generate_bird_animals.py。
- `ParkRestMotion.gd` 以既有模型骨架在執行時增補頭、耳及尾部動作。原始模型、圖集與相應署名仍依上文逐項授權。交通站體與車輛合批沿用專案原創造型。

## V2 development · canopy

- ParkCanopy.gd and art/canopy.gdshader are original work for Pond Journal. No downloaded textures, third-party generator or hosted service. The project draws broad leaves and conifer needles from two inline SVG definitions and creates the trunk, branches and leaf clusters deterministically from the existing scenery key. A seed local to the tree avoids consuming simulation randomness. The world keys reference the historical scenery catalog. Original source credits for those assets remain above.
- Rebuild with the Godot 4.7.2 Compatibility renderer by loading the title, a park or a supported scenery preview. No prepared mesh files are required. To render a fixed diagnostic view of the wind shader run `godot --fixed-fps 24 --audio-driver Dummy -s tools/remaster_grove.gd -- /tmp/leaves`, then `ffmpeg -framerate 24 -i /tmp/leaves/%03d.png -pix_fmt yuv420p -crf 16 -movflags faststart wind.mp4`.
- art/forest_lod.png is a project-generated 4 × 4 atlas of the 16 original tree meshes, rendered with the overview camera inclination on a transparent Godot SubViewport. It uses the order in ParkLandscape.TREES. After importing the project, regenerate via `godot --audio-driver Dummy --fixed-fps 24 -s tools/remaster_bake_forest.gd` and reimport with `godot --headless --editor --import`. Use a graphical environment for the first command. The full-detail tree geometry does not sample the atlas.

### 草原動物與圖集

- 2026-12-26，池畔手記專案原創。以 Python 3、NumPy 執行 `python tools/remaster_savanna.py`，透過 `tools/savanna_rig.py` 離線建立 `art/species/{lion,giraffe,zebra}.glb`。網格、固定種子 4439 的毛皮與圖案、UV、骨架、蒙皮、腳掌目標與五種動作皆由專案程式建立，無外部模型、付費 API 或雲端生成。保留舊版骨骼命名與片段時間協定。原 Animundo 資產及歷史版本仍保留原署名與 CC BY 4.0 授權說明。
- 用 Godot 4.7.2 執行 `godot --headless --editor --import`，有顯示器時執行 `godot --audio-driver Dummy -s tools/remaster_icons.gd` 後再匯入。採用原生骨架待機姿勢的透明背景縮圖。五張歷代圖集只更新第 8、14、33 格（起始編號 0），其他素材授權不變。成年雄獅的鬃毛共用軀幹骨架，市場候選及園內個體依性別與年齡顯示。

## 2026-12-26｜V2.0 開發中，園區邊界與步道
- 本專案原創 ParkEnclosure.gd、art/enclosure*.gdshader、art/trail.gdshader。由 Godot 4.7.2 在執行時沿木梁與金屬型材擠出截面，組合欄片、門扇、橋柱與斜撐。ParkConstructionView.gd 由格線鄰接產生路緣與標線。材料圖示在 ParkUI.gd 繪製並使用場景模型預覽。沿用舊資源鍵以保留查詢，替換模組的幾何由本專案建立。
- 沿用 Phase 24.2 已匯入的 Poly Haven [Oak Wood Planks](https://polyhaven.com/a/oak_wood_planks)、[Concrete Floor 02](https://polyhaven.com/a/concrete_floor_02)、[Gravel](https://polyhaven.com/a/gravel) 與 [Cobblestone Floor 02](https://polyhaven.com/a/cobblestone_floor_02)，[CC0 1.0](https://polyhaven.com/license)，無強制署名。既有 256 px 漫反射圖處理見 tools/import_phase242_assets.py，存於 art/formal/terrain/。重製版調整紋理取樣方向、混色與邊緣，未重新下載或購買素材。重現見 docs/remaster/edges。

## 2026-12-26｜V2.0 開發中，訪客與園區工作服
- 池畔手記專案原創，沒有外部模型、生成服務或付費素材。ParkPeople.gd 定義頭臉、髮型、眼鏡、背包、制服、相機、工作器具和關節，擠出截面並寫入頂點色。art/walker.gdshader 以 UV2 的四肢標記和實際步態驅動遠景。
- Godot 4.7.2 匯入後執行 `godot --headless -s tools/remaster_bake_people.gd`，重建壓縮網格庫 art/wardrobe.res。tests/people.gd 比對 125 件網格和原始程式的頂點、顏色、索引與遠景動畫通道。人物規格、測量及影片見 docs/remaster/people。

## V2 development · ponds and aquarium gallery · 2026-12-26
Original Pond Journal runtime meshes and shaders in ParkShore.gd, ParkGallery.gd, ParkClimate.gd and art/{bank,gallery,seabed,precipitation,pond,marine_surface,wetland_water}.gdshader plus wave.gdshaderinc. Generate from the park grid on construction or load. Reproduce with tools/remaster_water.gd. Reuses existing Poly Haven CC0 textures via tools/import_phase242_assets.py, with UV scaling, vertex tint and shader lighting.
- Shore rock, alpine · https://polyhaven.com/a/rock_ground
- Sand, desert · https://polyhaven.com/a/park_sand
- Walkway, boardwalk · https://polyhaven.com/a/oak_wood_planks
- Frame and equipment, concrete · https://polyhaven.com/a/concrete_floor_02

## V2 development · reef fish · 2026-12-26
Pond Journal original designs, skin weights, pigment maps, meshes and animation curves. No third-party geometry or animation tracks used for these four replacements.
- art/species/blue_tang.glb · palette surgeonfish with black flank and emarginate yellow caudal fin
- art/species/ocellaris_clownfish.glb · rounded fins and three dark-edged bars
- art/species/threadfin_butterflyfish.glb · eye band, dorsal filament and chevron marks
- art/species/lionfish.glb · thirteen dorsal spines and paired striped pectoral fans

Rebuild with python tools/remaster_reef.py (Python 3 and NumPy), godot --headless --editor --import, then godot -s tools/remaster_icons.gd -- --reef from the repository root. Reimport the two atlas PNG files. Run this after any historical Phase 24.5 atlas generation. The current inventory and hashes are in tools/marine_model_stats.json. Prior model credits retained above.

## V2 development · sharks and ray · 2026-12-26
Pond Journal original meshes, UVs, skin weights, pigment and motion curves. No external GLB data used. The Phase 24.5 selection history above remains for older releases.
- art/species/whale_shark.glb · broad terminal mouth, five paired gill slits, spot rows and pale bars
- art/species/blacktip_reef_shark.glb · black fin tips, pale bands, countershading and articulated tail
- art/species/scalloped_hammerhead.glb · lateral eyes and scalloped head section
- art/species/reef_manta.glb · paired cephalic fins and three articulated sections per pectoral fin
- ParkCatalogWater.gd and art/blue_water.gdshader · original orthographic marine studio backdrop in the market and encyclopedia

From the project root run python tools/remaster_pelagic.py (NumPy), godot --headless --editor --import, godot -s tools/remaster_icons.gd -- --pelagic in a graphical session, then reimport. This updates tools/marine_model_stats.json, tools/marine_original_stats.json and tiles 85–88 of art/{marine,reptile}_atlas.png. Run this after any regeneration of legacy Phase 24.5 content.

The sightline material art/gallery_post.gdshader is an original runtime shader using the interleaved gradient noise dither described by Jorge Jimenez in “Next Generation Post Processing in Call of Duty: Advanced Warfare” (SIGGRAPH 2014, https://www.iryoku.com/next-generation-post-processing-in-call-of-duty-advanced-warfare/). No third-party textures or source files imported for this shader.

## Marine mammals and dry landing · V2 development · 2026-12-26

Pond Journal project originals, authored for this repository. No third-party meshes, textures, recordings, paid services or runtime dependencies added. The three Animundo credits above for the former dolphin, dugong and ringed seal remain for historical builds and comparison recordings. These five new GLBs and their thumbnails supersede the earlier files.

- art/species/bottlenose_dolphin.glb · arched forehead, slender rostrum, dorsal fin and horizontal flukes
- art/species/dugong.glb · deflected muzzle, paired nostrils, bristles and flukes
- art/species/california_sea_lion.glb · external ears, raised neck and long foreflippers
- art/species/ringed_seal.glb · pale mottled rings, round head and lateral hind stroke
- art/species/sea_otter.glb · pale mask, articulated paws, webbed feet and tail
- ParkGallery.gd · original bevelled timber landing on pontoons with inset fasteners, using the existing enclosure finish

Rebuild with NumPy using python tools/remaster_mammals.py, then godot --headless --editor --import, godot -s tools/remaster_icons.gd -- --mammals on a graphical display, then import again. Geometry, pigments, UVs, bindings and 17 clips per model use the project's savanna_rig, remaster_reef and remaster_pelagic helpers. The atlas update covers slots 89–93 in both marine and reptile sheets. See tools/marine_model_stats.json for per-file hashes and counts.

## Marine turtles · V2 development · 2026-12-26

Pond Journal originals in art/species/green_sea_turtle.glb and art/species/hawksbill.glb. New shell profiles, scute and skin pigment, flippers, jaws and 17 clips per turtle. The historical Animundo green sea turtle attribution applies to prior builds and comparison footage. No external art or paid service added. Run python tools/remaster_turtles.py with NumPy, import with godot --headless --editor --import, run godot -s tools/remaster_icons.gd -- --turtles in a graphical session and import again. Both marine and reptile sheets use slots 94–95. Hashes and mesh statistics in tools/marine_model_stats.json.

## Ocean invertebrates and prehistoric swimmers · V2 development · 2026-12-26

Project originals by Pond Journal. art/species/giant_pacific_octopus.glb has eight articulated arms and pairs of suckers. moon_jelly.glb uses a translucent bell and pulsating rim. mosasaurus.glb, plesiosaurus.glb and ichthyosaurus.glb use individual body profiles, jaw pivots, fins and speculative pigments. These replace the corresponding earlier Blender assets. No new third-party material, paid service or runtime dependency. From the root run python tools/remaster_deep.py (NumPy), godot --headless --editor --import, godot -s tools/remaster_icons.gd -- --deep on a graphical display, then import again. Only slots 100–104 changed in the marine and reptile atlases. The source file inventory now covers all twenty marine animals. The older Animundo attribution entries remain for historical builds and comparisons.

## Office navigation · 2026-12-26

Six original SVG paths for habitat, visitors, breeding, population, conservation and weather in ParkUI.gd, rasterized at runtime by the existing icon loader. Pond Journal project artwork. No external assets. Management and research cards use the existing ParkSpecies thumbnail atlas.

## Canopy birds · 2026-12-26

Pond Journal originals. The blue_yellow_macaw, scarlet_macaw, sulphur_cockatoo, african_grey and toco_toucan GLBs in art/species replace the corresponding Blender originals. Body profiles, feather layout, face patterns, beaks, weights and all sixteen motion tracks are authored in tools/remaster_canopy.py using the local savanna_rig writer. No external asset input or paid service. See docs/remaster/canopy/README.md for generation and Godot atlas commands, tools/bird_model_stats.json for SHA-256 and geometry. Bird, marine and reptile sheets share the same five updated cells. Aviary support models retain their existing sources.

## Courtship and raptors · 2026-12-26

Pond Journal original artwork in art/species/{indian_peafowl,bald_eagle,snowy_owl,barn_owl}.glb and art/peahen.png. Regenerate with tools/remaster_plumage.py, which uses tools/remaster_canopy.py and tools/savanna_rig.py. Female and juvenile plumage is a separate albedo texture mapped onto the same body UVs. The adult male train is a separate skinned mesh. No paid services, external images or third-party models. The five earlier canopy birds also received new drink, forage and nest tracks. Their original V2 rig source remains tools/remaster_canopy.py. Updated file digests in tools/bird_model_stats.json. See docs/remaster/plumage/README.md for import, thumbnail generation and reproduction. The earlier Blender model credits remain for prior versions.

## Waterbirds and kiwi · 2026-12-26

Original Pond Journal geometry, colour patterns, joint placement and motion for art/species/{great_white_pelican,white_stork,north_island_kiwi}.glb. Source in tools/remaster_waders.py, with the existing repository rig writer, palette helpers and bird generator. Project terms apply. No new external models, textures, paid services or attribution requirements. The three atlases use the same original renders in slots 79–81. See docs/remaster/waders/README.md and tools/bird_model_stats.json for reproduction and digests.

## Pterosaurs · 2026-12-26

Pond Journal original reconstruction of Pteranodon, Quetzalcoatlus and Rhamphorhynchus in art/species. Authoring source tools/remaster_pterosaurs.py uses the repository skin writer, loft helpers and animation inventory. Project terms apply. Colours, gait and soft tissue are artistic interpretations. No new external artwork, paid service or attribution obligations. Reproduction and dependencies in docs/remaster/pterosaurs/README.md, file digests in tools/bird_model_stats.json. New renders limited to atlas slots 82–84.

## Freshwater birds and sediment · 2026-12-26

Pond Journal original meshes, paint and motions in art/species/rockhopper.glb and flamingo.glb. Regenerate using tools/remaster_marsh.py. The earlier Gobkit attribution for the penguin and Blender notes for the flamingo describe the historical versions only. The previous licensed source is not an input to these two new meshes. Project terms apply. The old gesture timing data remains in ParkAnimalActionData.gd with joint names updated for the new skin. See tools/wetland_model_stats.json for digests and docs/remaster/marsh/README.md for the rebuild. Slots 60 and 61 only changed on wetland, bird, marine and reptile sheets. ParkShore.gd generates an original moulded floating ring. Original riverbed.gdshader reuses the existing desert.jpg and gravel.jpg from art/formal/terrain with their existing credits and ground_blend.gdshaderinc. No new third-party assets or paid services.

### River mammals and reed beds · 2026-12-26

Original to Pond Journal, NT$0. Rebuild art/species/{eurasian_otter,beaver,platypus}.glb with Python 3, NumPy and tools/remaster_river.py. Geometry, UV coat pigments, armatures and 15 motions per animal are authored here with the project's savanna_rig.py, quaternion and palette helpers. No external model, texture or animation inputs. tools/wetland_model_stats.json records the GLB checksums. The Gobkit beaver and Blender otter and platypus credits above concern prior editions. Rebuild their four atlas entries per species in Godot with tools/remaster_icons.gd -- --river. Original wetland reed clusters are generated from ParkShore.make_reeds with seed 3492. No additional third-party attribution or service is required for these changes.

### Crocodilians and freshwater facilities · 2026-12-26

Original to Pond Journal. The earlier Blender entries for nile_crocodile and american_alligator cover the prior versions. Rebuild the GLBs with tools/remaster_crocodilians.py (Python 3 and NumPy). It writes procedural scale pigments, original skinning and 15 animation clips per model using the project's savanna_rig and existing motion and colour helpers. The Nile crocodile retains the game's three additional gestures. Rebuild atlas entries 65 and 66 using tools/remaster_icons.gd -- --crocs. Checksums and topology are in tools/wetland_model_stats.json.

ParkWetlandProps.gd builds ten original equipment and landscape meshes at runtime from the project's own ParkShore geometry helpers. The existing glass pane, vegetation and enrichment ring are separate. No new third-party materials, fees or additional licensing requirements.

### 2026-12-26 · Floodplain
Pond Journal / 池畔手記專案原創。綠森蚺、紅耳龜與北極熊的網格、蒙皮、表面圖案、骨架及 15 段動作由 [remaster_freshwater.py](tools/remaster_freshwater.py) 生成，沿用專案自製 Skin 與龜甲工具。無外部模型、貼圖或另行署名要求，沿用專案權利。供棲地、市場、百科與四份舊圖集使用。[重建及擷取](docs/remaster/flood/README.md)，逐檔摘要見 tools/wetland_model_stats.json。

### 2026-12-26 · Bamboo forest
大熊貓、小熊貓、馬來熊的表皮、造型、骨架與動作由池畔手記專案原創 [remaster_forest.py](tools/remaster_forest.py) 生成。吊掛式餵食器由 [ParkCanopyRack.gd](ParkCanopyRack.gd) 以專案木材、接頭與框架網格工具構建。沿用專案權利，無新增外部素材、付費或第三方署名要求。[重建與驗收](docs/remaster/forest/README.md)，摘要見 tools/world_model_stats.json。

### 2026-12-26 · Felidae
老虎、美洲豹、花豹、雪豹、獵豹及歐亞猞猁為池畔手記專案重新製作的動物模型。由 [remaster_cats.py](tools/remaster_cats.py) 呼叫專案既有 savanna_rig.py 與 remaster_savanna.py 生成網格、毛皮圖案、骨架與動作，並重繪市場及百科圖集。沿用專案權利，無新增外部資產或第三方署名義務。舊資產來源保留以追溯對照畫面。[統計](tools/felid_model_stats.json) 與[製作紀錄](docs/remaster/cats/README.md)。

### 2026-12-26 · 圖集最佳化
沿用 40 份專案原創 GLB 及雌孔雀圖案。由 tools/savanna_rig.py 與 tools/remaster_plumage.py 在產生資產時排除未用區，同步修正 UV。原作者及權利不變，無新增素材。[物種清單、重建與驗證](docs/remaster/atlas/README.md)。

### 2026-12-26 園區服務建築
- ParkEcoStation.gd 的屋面、百葉、棚架、門窗、盆栽及固定設備為本專案原創。ParkArchitecture.gd 按設施類型生成及共用，以 tools/visual_stations.gd 重現。既有 Kenney Building Kit、Furniture Kit、Survival Kit、City Kit Roads（CC0，來源及 art/formal/licenses 如上）用於地板、門檻及家具，調整擺位及縮放。沿用專案 Noto Sans CJK TC 字型（SIL OFL 1.1）。未加入外部下載。

### 2026-12-26 灰狼、赤狐、澳洲野犬
- art/species/{wolf,fox,dingo}.glb 及各圖集第 5、7、32 格為《池畔手記》原創。tools/remaster_canids.py 使用 NumPy、自有 savanna_rig.py、remaster_savanna.py 的四足骨架與 remaster_cats.py 的尾部姿勢演算法，建立耳廓、鼻樑、牙床周圍、尾毛及分區毛色。tools/canid_model_stats.json 記錄 SHA256、面數、骨架與動作。重現指令見 docs/remaster/canids/README.md。
- 前述 Quaternius 灰狼、赤狐及 Gobkit 澳洲野犬來源保留供歷史版本及對照影片查核。此次新網格與動作未複製舊 GLB。無新增外部素材或付費服務。

### 2026-12-26 斑鬣狗
- 新版 art/species/hyena.glb 由本專案 tools/remaster_hyena.py 生成，使用自有四足骨架、分區斑點、耳廓與背鬃幾何，原生動作及縮圖重現方式見 docs/remaster/hyena/README.md。SHA256 為 28d326432fcdeea711cf9fad82da691335cc2436cd804c871c62f98b9a506231。無新增第三方下載。
- 舊版 [Animundo Hyena](https://animundo.app/animals/hyena/) 的 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 署名保留。舊遊戲調整比例、播放動作及趴臥校正後的渲染僅供舊新比較。新模型未沿用該網格。

### 2026-12-26 六座生涯園區照片
- art/career/story_*.jpg 為本專案實際 Godot 4.7.2 場景輸出，攝影及選景腳本 tools/story_postcards.gd，使用劇情開局的水豚、鹿、長頸鹿、金剛鸚鵡、黑鰭礁鯊及研究建築。場景內現有模型、植栽、建材、字型授權及署名依本檔既有明細，未新增外部下載。照片只用於劇情選擇及對照。重現與限制見 docs/remaster/journeys/README.md。

## 2026-12-26｜園區與行動介面 V1.6.1

- 本專案原創。ParkEcoStation.gateway 由木構支架、曲面屋頂、格柵與花台合批產生，ParkLandscape 套用於新舊入口。ParkGreenbelt 重用 ParkCanopy 和既有 forest_lod.png，依施工格網產生林帶及地表遮蔽貼圖。既有地表、站體、物種縮圖及材質授權沿用各原始條目。
- 本專案原創。ParkUI.ICONS 內新增地圖、播放、暫停、葉片、手冊和旗幟向量圖示，Godot 直接解析。art/formal/ui/journal_{panel,key,active,off}.svg 為原創九宮格介面貼圖。art 下的 meadow、formal_surface、enclosure、trail 與 wave 為現有著色程式延伸。無新增外部模型、字型、付費素材或服務。

## 林伯 / Original keeper portrait (V1.6.3, 2026-12-27)
Original vector drawing and expression variants authored for Pond Journal in
[ParkLin.gd](ParkLin.gd). Used in the tutorial and field guidance. Rendered
locally by Godot with blink and nod animation. No third-party assets,
remote service, additional attribution or paid dependencies.

## V1.6.4 UI fallback
- ParkUIFallback.gd embeds 91 glyphs from Noto Sans CJK TC Regular (Google / Adobe, https://github.com/notofonts/noto-cjk, SIL OFL 1.1, FontLicense.txt) and two symbols from DejaVu Sans (DejaVu project, https://dejavu-fonts.github.io/, Bitstream Vera / public domain additions, FontSymbolsLicense.txt). Both fonts were subset locally from the Debian packages with tools/refresh_ui_font.py. The same fallback chain serves the UI and park signs.
