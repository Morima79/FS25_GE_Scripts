# Import placeables from a savegame

[Deutsch](../../Workflows/ImportSavegamePlaceables.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Requirements

Use a savegame created from the current map after saving it. All map objects need unique `uniqueId` values. Permanent nodes must match their `isPreplaced` entries. Run **Validate Data** first if unsure. After **Add Missing Unique IDs**, save the map and create a fresh savegame. Older saves lack the new IDs.

## Review the import

1. Choose **Placeables → Import Savegame** and select the savegame’s `placeables.xml`.
2. Compare map and savegame totals, map-only entries, overlap and the number to import.
3. **Cancel if the map is uncertain or the overlap is unexpectedly zero.** In the example, all nine map entries are map-only.
4. If everything matches, confirm and wait for XML and previews to reload. The toolkit checks preplaced synchronisation again immediately before writing.

![Import review with nine map entries, one proposed import and a warning that no IDs match](../../images/09SavegameReview.jpg)

## How matches work

Generated `placeable...` and `preplaced_...` IDs match by the final 32 hash characters, so conversion preserves identity. Other IDs must match in full and exactly. Missing, duplicate or ambiguous IDs stop the import before writing.

A child without `onCreate` can still duplicate a preplaced ID. Resolve the conflict with [Validate Data](ValidateAndRepairData.md) before retrying.

## What changes

The toolkit backs up the XML and adds only missing objects. It keeps child tags and attributes unrelated to the savegame, strips `age`, `price` and `farmId` from the imported subtree and sets `boughtWithFarmlandOverwrite="true"`. It converts map-internal `$moddir$` paths to map-relative paths, keeps external references and adds missing dependencies.

The toolkit looks for the nearest `modDesc.xml` above the target XML. This works with `map/config`, `maps/mapEU/config` and custom layouts. It makes a path relative only if the map folder, `modName` and the mod name in `$moddir$` agree and the file belongs to that map. A local file with the same name cannot override an external mod. Check the association before importing if you renamed the project folder.

Repeating the same import leaves the XML unchanged and creates no extra backup.

## Verify the result

Check the confirmed count, absence of duplicates, map and external paths, dependencies in `modDesc.xml` and preview loading. Investigate new errors before continuing.
