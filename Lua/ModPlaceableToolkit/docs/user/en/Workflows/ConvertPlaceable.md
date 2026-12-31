# Convert a placeable to a preplaced object

[Deutsch](../../Workflows/ConvertPlaceable.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Eligible objects

You can convert regular base-game or map objects and barns with a `husbandryFence`. Mod objects, regular fences, rice fields and entries with missing, duplicate or ambiguous identities are excluded.

## Convert the selection

1. Select the object in the toolkit tree and adjust its preview if necessary. Without a loaded preview the toolkit uses the XML transform.
2. Choose **Convert Placeable** and verify the confirmation prompt.
3. Confirm and inspect the new `preplaced_*` node in the Scenegraph.
4. Save the map in GE. Otherwise the converted XML survives but the permanent object may disappear.

## What changes

The toolkit creates `preplacedPlaceables` if necessary and adds a referenced object. It removes `modName`, `filename`, `position` and `rotation` from the entry in `placeables.xml`, sets `isPreplaced="true"` and adjusts the ID prefix where necessary in one XML transaction.

The last 32 hash characters of a generated ID preserve its identity. Custom IDs, supported metadata, child elements and unknown attributes are retained. A barn’s embedded fence is rebuilt below the new node.

## Verify the result

Check the flag, absence of a regular XML transform and identical `uniqueId` values on the node and entry. Confirm the parent and any barn fence, save and reopen the map.

For base-game objects the node’s `xmlFilename` must begin with `$data/`. Older `data/` references point inside the map. Check the source before adding a dollar sign. Existing nodes are left unchanged.

![South pump now appears as PREPLACED READY in the Water supply group](../../images/10ConvertedPlaceable.jpg)
