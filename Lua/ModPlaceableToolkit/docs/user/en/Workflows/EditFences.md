# Edit fences

[Deutsch](../../Workflows/EditFences.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Create a fence

1. Aim the GE camera at the terrain where you want to start.
2. Choose **Fence → Insert New Fence**. Wait for the catalogue and pick a base-game, map or mod design. ZIP entries come from the store items in `modDesc.xml`.
3. Confirm to create a segment one panel long. The toolkit backs up the XML, writes the entry and selects the endpoint. Cancelling or closing the picker leaves XML and previews untouched.
4. Move the endpoint using the gizmo and choose **Save Selected Changes**.

## Copy model coordinates

Select a point or gate in the tree or Scenegraph. In a short window choose **Coordinates** and return with **Editing**. Taller windows show both panels at once.

Wait for the preview to settle. **Model position / gate start** shows the point or first gate post. **Gate end** shows the second post. Click **XYZ** for the vector or **X**, **Y** or **Z** for one value. Use **Ctrl+A** and **Ctrl+C** to copy even partially visible values.

These read-only fields reflect the current model including pending edits. Barn fence heights may differ from the terrain projection. Move objects in GE.

## Position a fence or section

Expand a fence and section. Enable **Jump to** and **Jump Fence Points** to frame a selected point.

| Selection | Effect |
|---|---|
| Fence root | Move or rotate the complete regular fence. |
| `fenceSeries_###` | Move or rotate one connected section. |
| Fence point | Move the corresponding start, joint or end. |
| Gate | Move the rigid gate as a unit within structural limits. |

GE previews follow stable transforms. **Update Fence Preview** refreshes geometry without writing XML. Scaling and X/Z tilt are reset. Barn fences follow their buildings and only unlocked points and gates can move independently.

![End point selected in Section 001 with model coordinates and the 3D gizmo](../../images/05FencePointSelection.jpg)

For sloping gates or obstruction by ground, [check the terrain](ValidateAndRepairData.md#check-and-level-terrain).

## Auto-adjust panel length

**Auto-adjust panel length** starts enabled for each map. Drag one point and pause. The free end snaps along the segment to the nearest permitted horizontal length. The status bar reports the adjustment. Height follows the terrain. Save to persist the change.

Without `maxScale`, the fence needs whole panels. For scalable fences only the last panel varies. With a 2 m base length and factor 1.2, the last panel can measure 1.60–2.40 m. A 2.70 m segment snaps to 2.40 m and a 3.20 m segment to 3.60 m. Ties favour the shorter option.

An excess of up to 0.5 mm over the maximum leaves the point in place without a gap report. Starting an additional panel requires the exact XML minimum. Only a correction that lengthens a segment rounds up to a safe millimetre. If one segment exceeds 65,536 panels its geometry is skipped. Check its coordinates and panel length.

Both ends can snap. At a joint both neighbours must fit. The toolkit may adjust the opposite free end instead. If no proposal works, the dragged point stays where you left it. Gates, fixed barn anchors, whole sections and joining ends take priority. Turn snapping off for free placement. **Validate Data** still detects gaps.

## Change segments and sections

| Command | Result |
|---|---|
| **Insert New Fence Section** | Adds an independent section to the regular fence at the spawn point, one panel long, and selects its endpoint. |
| **Insert Segment at Point** | Splits at an editable point. For a selected gate it splits the regular panel after it, or before it if needed, keeping the gate intact. |
| **Reverse Fence Section** | Swaps start and end of an unambiguously directed regular section. |
| **Open/Close Fence at Point** | Opens a closed series at a joint in the preview or closes an unchanged temporary opening. Pull the ends apart and save to keep a gap. |
| **Delete Segment at Point** | Removes or merges the identified segment, gate or section. A remaining boundary gate moves as a unit with its unambiguous inner connection and is selected as `gate_###`. |

Insertion, reversal and partial deletion first save necessary pending changes on the same fence.

## Insert a gate

1. Select a suitable fence point and choose **Insert Gate at Point**.
2. Wait for compatible sources to load. Check the source and width in the catalogue. GE displays a store image in the viewport if available.
3. Choose **Insert**. The segment must be at least as long as the gate’s fixed width.
4. Check the connection. The tree and Scenegraph select `gate_###`.

![Gate catalogue showing the source, design and width of each choice](../../images/04GateCatalog.jpg)

A matching design inserts directly. A different gate becomes a separate single-segment fence with any required mod dependencies. Husbandry fences accept their own design only.

With automatic adjustment enabled, the opposite point of the remainder can move while the gate keeps its position and width. A locked point, ambiguous connection or incompatible neighbouring lengths prevents that correction. Run **Validate Data** and review any `FENCE_PANEL_GAP` proposal.

![New gate selected in the tree with both ends listed on the Fence tab](../../images/15InsertedGate.jpg)

## Edit a husbandry fence

Expand the barn and select an unlocked point or a complete gate. Building anchors appear as `[LOCKED]`. Moving or rotating the barn moves the fence preview with it. For a preplaced barn, save the building transform in the map I3D and eligible fence edits through the toolkit.

## Join and close sections

A moving end can snap to exactly one suitable start within 0.5 m horizontally, adopting its full height. Only an unambiguous `end → start` joins. Branches, `start/start` and `end/end` contacts stay separate. Snapping affects the preview until you save.

Save unrelated object, metadata and fence edits separately first. Saving a connection between two regular fences of the same design merges their entries. The one with more segments survives. Ties favour more gates, then the `end` side. The other segments are prepended or appended in travel order and the redundant entry and preview are removed. Different designs remain separate.

## Save and check

Inspect the geometry and use **Update Fence Preview** if needed. **Save Selected Changes** identifies the fence from a point or section. Use **Save All Changes** for multiple fences. Read the status bar, console and Git diff.

Edited segments are written in travel order. Separate sections stay separate. Attribute order is `id`, `start`, `end`, followed by other attributes alphabetically.

## Safeguards

- Gate widths and internal connections are protected. Invalid transforms revert to the last valid preview.
- Terrain projection of a barn fence alone does not write XML. See [height alignment on save](ValidateAndRepairData.md#check-barn-anchors).
- Targeted structural actions preserve other previews and their pending edits.
- Removing the last element can delete a whole regular temporary fence entry. It does not automatically delete a permanent preplaced object or a barn.
