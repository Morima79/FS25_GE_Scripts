# Validate and repair data

[Deutsch](../../Workflows/ValidateAndRepairData.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Run validation

1. Choose **Validate Data**. If preview edits are pending, confirm saving them together first. **No** cancels validation and preserves the preview.
2. Wait for the toolkit to read the current `placeables.xml` into the cache. The scan sees external changes without **Reload XML Data** and leaves existing previews in place.
3. Check the status bar, dialogs and console. The scan is read-only. Decide on each proposed repair separately.

## Check and level terrain

Validation compares saved segments with the current terrain. The console identifies the object, segment and measurement.

| Message | Meaning |
|---|---|
| `FENCE_SLOPE` | Slope exceeds `maxSlopeAngle` (default 45°). For gates the lower limit from `maxVerticalAngle` also applies. |
| `GATE_HEIGHT` | Post height difference above 5 cm raises a warning, above 20 cm an error. |
| `GATE_TERRAIN` | Ground between posts rises more than 5 cm above the gate start height. |
| `GATE_SWING` | Ground in the estimated swing area rises more than 5 cm above the reference height. |

These checks are aids. Even level posts can leave a gate obstructed on a slope. The toolkit checks both sides for swing gates. Test opening direction, clearance and collisions in game.

1. Back up your map. Select exactly one gate node or a placeable root with defined `levelAreas` in the Scenegraph.
2. Choose **Advanced → Level ground under object**. Review the target height, point count and largest change. The transition may affect adjacent ground.
3. Confirm. Gates use ground height at the first post. Other objects use root height. Unresolved areas leave the terrain unchanged.
4. Inspect the result. **Undo terrain leveling** applies only to the last operation in this toolkit session. If any affected heights changed in the meantime, undo stops.
5. Reload previews, validate again and clear previews before saving the map in GE. Saving object XML alone cannot preserve terrain.

## Reconcile preplaced objects

| Situation | Action |
|---|---|
| Node exists but XML entry is missing | Rebuild the entry from `uniqueId` and supported user attributes after backup, or delete the node. |
| `isPreplaced` entry exists but node is absent | Remove the entry after backup. XML lacks the geometry and transform required to reconstruct the object. |
| Missing Scenegraph ID | Restore the correct ID manually. |
| Two independent objects share an ID | Compare the reported nodes and correct the assignment manually. |
| An older model repeats the ID of its root | **Validate Data** offers **Remove duplicate model ID?** only when it recognises the exact structure. |

**In the model ID dialog**, **Yes** removes only the extra ID on the model. **No** cancels. The root and XML remain unchanged. Validate again, save the map in GE and reopen it. If there is no offer, check the nodes manually. Ambiguity blocks deletion and metadata edits for that object as well as savegame import.

![Missing XML entry prompt with separate actions for creating the record and deleting the node](../../images/06PreplacedRepair.jpg)

**In the pictured missing XML entry dialog, No deletes the node and its children.** Read the prompt carefully. Save the map in GE to persist a Scenegraph deletion.

## Add missing IDs

For regular entries without `uniqueId`, select **Advanced → Add Missing Unique IDs**. Check the count, confirm the backed-up change and save the map. Create a fresh savegame before importing. Adding missing IDs does not resolve duplicates or ambiguous identities.

## Check panel gaps

Validation uses the design of each regular or barn fence. Look for `FENCE_PANEL_GAP` with the object, segment, length and difference. `FENCE_PANEL_UNRESOLVED` means the definition could not be resolved.

FS25 permits the first panel to fall up to 10 mm below its actual minimum. In that case the preview shows a full panel and no repair is proposed. Later panels require the full minimum. A fraction of a millimetre can matter. Differences below 1 mm are logged in millimetres.

Review the proposed points. **No** leaves the XML unchanged. **Yes** backs it up, writes the corrections together and updates loaded previews. Gates and fixed barn anchors stay put. Validate again, especially after ID, preplaced or anchor repairs. Adjust unresolved points manually.

## Check barn anchors

For a `husbandryFence`, the first XML start and last XML end must match the outer building anchors in the barn XML. Look for `HUSBANDRY_FENCE_START_MISMATCH` and `HUSBANDRY_FENCE_END_MISMATCH`. The toolkit briefly loads the barn model if no preview exists.

A horizontal discrepancy above 50 cm at either end or a break in the adjustable fence excludes the entire barn from automatic anchor repair. Inspect it manually. For horizontal gaps above 10 mm between successive segments in the adjustable final section, the log gives both segment numbers. Unconnected start and end pieces have their own diagnostic.

The confirmation lists each barn once by number and name. Check the log for overflow and per-end offsets in centimetres. X and Z point towards the anchor. Height differences alone trigger no anchor warning.

Confirming creates a backup, changes only mismatched outer segment ends and rebuilds just the affected barn fence preview. If preview edits are pending, save or discard them using **Reload XML Data** and validate again. Changes to the model, position, rotation or segment path in XML while the dialog is open cancel repair. Reload and repeat validation.

**Save All Changes** aligns regular and barn fence heights with the terrain even after terrain-only changes. A merge also accounts for the remaining fences. **Save Selected Changes** limits whole-fence or barn operations to the selected object and partial operations to the saved points. Alignment preserves X and Z and keeps the existing Y if no valid sample is available. It does not level the map.

## Update dependencies

**Update Dependencies** compares external mods in `placeables.xml` and the adjacent `vehicles.xml` against `modDesc.xml`. It adds missing entries, removes duplicates and the map’s own mod ID and preserves unknown entries. Deleting an object removes a dependency only when no other placeable or vehicle needs it. The three stock maps without their own mod descriptor skip this comparison.

## After a repair

Save the map if the Scenegraph changed. Run **Reload XML Data**, then **Validate Data**. Check that the original issue is gone and no new one appeared. Review the XML, `modDesc.xml` and map I3D in Git.
