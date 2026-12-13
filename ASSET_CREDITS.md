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
