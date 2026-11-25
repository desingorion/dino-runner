# Créditos de assets

| Recurso | Archivo en el proyecto | Autor | Licencia | Fuente |
|---|---|---|---|---|
| Fuente **Fredoka** (variable, peso 600 vía `FontVariation`) | `assets/fonts/Fredoka.ttf` (155 KB) | The Fredoka Project Authors (Milena Brandão, Hafontia) | SIL Open Font License 1.1 — texto completo en `assets/fonts/Fredoka_OFL.txt` | https://github.com/google/fonts/tree/main/ofl/fredoka (descarga directa: https://github.com/google/fonts/raw/main/ofl/fredoka/Fredoka%5Bwdth,wght%5D.ttf) |

La OFL permite usar, incrustar y distribuir la fuente en juegos, incluidos los comerciales, siempre que se acompañe de la licencia y no se venda la fuente por separado.

## Kenney Nature Kit

Fuente: https://kenney.nl/assets/nature-kit · Autor: Kenney · Licencia: CC0 1.0.  
Licencia incluida en `assets/external/kenney_nature_kit/LICENSE.txt`.

- `tree_oak.glb` — Kenney, CC0, Nature Kit.
- `flower_yellowC.glb` — Kenney, CC0, Nature Kit.
- `log_large.glb` — Kenney, CC0, Nature Kit.
- `cactus_tall.glb` — Kenney, CC0, Nature Kit.
- `rock_tallA.glb` — Kenney, CC0, Nature Kit.
- `cliff_blockHalf_rock.glb` — Kenney, CC0, Nature Kit.
- `tree_palm.glb` — Kenney, CC0, Nature Kit.
- `lily_large.glb` — Kenney, CC0, Nature Kit.
- `canoe.glb` — Kenney, CC0, Nature Kit.
- `stone_largeA.glb` — Kenney, CC0, Nature Kit.
- `tree_pineTallA_detailed.glb` — Kenney, CC0, Nature Kit.
- `tree_detailed.glb` — Kenney, CC0, Nature Kit.
- `crops_bambooStageB.glb` — Kenney, CC0, Nature Kit.
- `plant_bushDetailed.glb` — Kenney, CC0, Nature Kit.
- `campfire_stones.glb` — Kenney, CC0, Nature Kit.
- `campfire_logs.glb` — Kenney, CC0, Nature Kit.
- `rock_largeA.glb` — Kenney, CC0, Nature Kit.
- `mushroom_redGroup.glb` — Kenney, CC0, Nature Kit.
- `tree_default_dark.glb` — Kenney, CC0, Nature Kit.
- `flower_purpleC.glb` — Kenney, CC0, Nature Kit.
- `statue_columnDamaged.glb` — Kenney, CC0, Nature Kit.
- `statue_head.glb` — Kenney, CC0, Nature Kit.
- `sign.glb` — Kenney, CC0, Nature Kit.
- `hanging_moss.glb` — Kenney, CC0, Nature Kit.
- `mushroom_tanGroup.glb` — Kenney, CC0, Nature Kit.
- `tree_pineRoundA.glb` — Kenney, CC0, Nature Kit.
- `statue_obelisk.glb` — Kenney, CC0, Nature Kit.
- `pot_large.glb` — Kenney, CC0, Nature Kit.
- `tree_blocks.glb` — Kenney, CC0, Nature Kit.
- `statue_ring.glb` — Kenney, CC0, Nature Kit.
- `bridge_stoneRoundNarrow.glb` — Kenney, CC0, Nature Kit.

## Recursos propios (sin descargas)

- **Dinosaurio** `assets/models/dino_professional.glb`: modelo original del proyecto (fuente en `source_assets/dino_professional.blend`).
- **Música y efectos** `assets/audio/*.wav`: generados localmente para el proyecto (mono, 22 050 Hz; Godot los comprime con QOA al importar).
- **Decorado adicional, obstáculos, monedas, montañas, nubes y partículas**: geometría procedural de Godot (`BoxMesh`, `CylinderMesh`, `SphereMesh`...) creada por código.
- **Texturas de pista/suelo y punto de partícula**: `NoiseTexture2D` y `GradientTexture2D` generadas en memoria al arrancar, sin archivos en disco.
- **Escudo de inmunidad**: shader propio incluido en `scripts/player/player.gd`.
