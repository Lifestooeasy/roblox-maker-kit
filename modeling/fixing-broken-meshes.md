# Holes and broken meshes

For meshes from a generator. This is what we saw with one kind of generator. Yours may behave differently.

## Why it happens
A generated mesh is often not one surface. It is a pile of thousands of loose shells that only touch. "Clean-up" steps work by **deleting faces**, so they delete walls (`pipeline.md`, step 5).

## Find out which step broke it
Render the model after every step, with **backface culling on** (Roblox does not draw the back of a face by default). The first picture with a hole names the guilty step. Do this before you change any setting.

## What did not work
| Tried | What happened |
|---|---|
| Letting the decimator eat open edges to reach the budget | thin shells became needles; triangle counts still looked fine |
| "Repair non-manifold edges" | split the model into many pieces, or deleted surface |
| Removing small pieces **by face count** | a flat wall has few triangles, a speck can have many. Filter by the piece's size instead |
| Voxel remesh on thin buildings | walls crumbled |

## What did work
1. **Decimate first**, clean almost nothing.
2. **Give it more triangles.** Buildings that stay full of holes at a few thousand often close at 10,000 to 20,000.
3. **Wrap it.** "Alpha wrap" stretches a new closed skin over the whole model. It is in [CGAL](https://doc.cgal.org/latest/Alpha_wrap_3/index.html) and in [PyMeshLab](https://github.com/cnr-isti-vclab/PyMeshLab) (GPL-3.0). The skin also covers gaps you wanted open (doorways, lattice), so compare with the original.
4. **One flat colour per triangle** instead of a painted texture, after a wrap: take the colour from the original near each triangle (the middle value of a few neighbours, not the single nearest). Far fewer triangles and a much smaller file than the painted version. It looks faceted on purpose.

For very detailed things (thatch, window frames) no repair step recovered what the generator never made solid. Then simplify the idea, build it from parts, or get the model another way (`ways-to-get-models.md`).

## Check with numbers, then look
- `tools/check_mesh.py`: open edges. But zero open edges can still hide dents and pockets, and a model made of many shells can have open edges and look fine. Also compare the shape (`compare_shapes.py`) and look (`turntable.py`).
- If you copy colours between two meshes, print the average distance to the point each colour came from. A large one usually means one mesh is Y-up and the other Z-up.

## Licences
PyMeshLab is GPL-3.0. CGAL says most of its geometry packages are GPL ([licence](https://www.cgal.org/license.html)); we did not confirm the wrap package by itself. The GPL covers the **program**; running your models through it does not normally put them under the GPL ([GNU FAQ](https://www.gnu.org/licenses/gpl-faq.html#GPLOutput), not re-read by us now). Shipping the tool's code inside your own product is different.

Automatic "quad remeshers" such as [Instant Meshes](https://github.com/wjakob/instant-meshes) (BSD 3-clause) were tried on these shell piles and did worse than plain decimation.
