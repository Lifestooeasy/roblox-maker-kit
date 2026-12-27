# Four ways to get a model

| Way | Good for | Money | Your time | Watch out for |
|---|---|---|---|---|
| **Shapes in code** | Blocky or round things, many variants, creatures made of pieces | free | you write it, or an AI agent does | looks like parts unless the design is good |
| **Studio's generators** | Props, quick tries | check Roblox's current terms | seconds to minutes per try | quality varies; look at every result |
| **Local generation** (open models on your computer) | A consistent set in your own style | free; needs a strong computer | long setup, then minutes per model | licences, broken meshes |
| **Buying or free libraries** | Trees, rocks, furniture, anything common | free to paid | minutes | licence, mixed styles, hidden scripts |

**Simple rule:** code for what is geometric or comes in many variants; a library for common props; a generator for organic one-offs; hand work for the two or three things players stare at.

## Shapes in code
- **Parts** (blocks, balls, cylinders, wedges) put together by a script. No upload, no moderation wait, you can change sizes and colours while the game runs.
- **[EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh)**: triangles made by a script (see `tools/LoadMesh.luau`). No upload either. Editable meshes cost memory, and published games must switch the API on.
- **Trap:** hundreds of loose parts per object get slow on phones. Count parts.

## Studio's generators
| Tool | What you get | Limits seen in the tool |
|---|---|---|
| Mesh generation (Assistant) | A textured mesh from words or a picture, can be split into named parts | up to 20,000 triangles, up to 8 named parts |
| Procedural model (Assistant) | Parts built by a generator script with settings (size, counts, colours) | you can regenerate variants by changing an attribute |
| Mesh segmentation | Cuts one mesh into named pieces (door, wheel) | up to 5 names |
| [`GenerationService:GenerateModelAsync`](https://create.roblox.com/docs/parts/model-generation) | Generation from inside your game | read the page for the schemas it supports |

Roblox changes these often. Older `GenerateMeshAsync` code is out of date.

## Local generation
Words → a reference picture → a 3D model → low-poly. See `pipeline.md`. Worth it when you need many things that look like one family, and you have a fast computer.

A desktop app for Macs does picture-to-3D with a window instead of commands: [Modelr](https://github.com/ZimengXiong/Modelr) (the app is MIT). Its models are Hunyuan3D, whose licence is restricted (below).

## Buying and free libraries
- **[Creator Store](https://create.roblox.com/store)**: free and paid. **Open every free model and search it for scripts** before you keep it; unknown scripts can be backdoors.
- **CC0 libraries** such as [Kenney](https://kenney.nl/assets) and [Quaternius](https://quaternius.com): free to use in commercial games. Read the licence on the pack you take.
- Paid marketplaces: check that the licence allows use inside a game where others can see the mesh.
- Keep a note for every outside file: where from, which licence, date.

## Licences of open models (checked December 2026, read them yourself)
"Commercial" means you may use the results in a game that earns money.

| Model | Job | Licence | Use it? |
|---|---|---|---|
| [Z-Image-Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo) | text → picture | Apache-2.0 | yes |
| [FLUX.2 klein **4B**](https://huggingface.co/black-forest-labs/FLUX.2-klein-4B) | picture editing | Apache-2.0 | yes. The **9B** one is non-commercial |
| [Qwen-Image-Edit-2509](https://huggingface.co/Qwen/Qwen-Image-Edit-2509) | picture editing | Apache-2.0 | yes. Add-ons (LoRA files, small extra weights by other people) have licences of their own; we name none, because we confirmed none |
| [BiRefNet](https://github.com/ZhengPeng7/BiRefNet) | cut out the background | MIT | yes |
| [Pixal3D](https://huggingface.co/TencentARC/Pixal3D) | picture → 3D | MIT, with third-party parts under their own terms (read its NOTICE) | probably, see the note below |
| [TRELLIS.2](https://huggingface.co/microsoft/TRELLIS.2-4B) | picture → 3D | MIT | probably, see the note below |
| [Hunyuan3D](https://huggingface.co/tencent/Hunyuan3D-2/blob/main/LICENSE) | picture → 3D | Tencent licence: **not** for the EU, UK or South Korea; extra permission above 1 million monthly users | avoid |
| RMBG-2.0 | cut out | non-commercial | no |

The code of a program and the weights of its model can have different licences. Check both.

**Parts inside the two MIT 3D models:**
- They look at the picture with **DINOv3**, which has [Meta's own licence](https://github.com/facebookresearch/dinov3/blob/main/LICENSE.md). It is not an open-source licence: you must accept it, and it forbids some uses (military ones, for example). We found no sentence that forbids earning money, but we are not lawyers.
- The original TRELLIS.2 program can also install **nvdiffrast**, whose [licence](https://github.com/NVlabs/nvdiffrast/blob/main/LICENSE.txt) allows research and evaluation only. Look whether the version you run uses it.
