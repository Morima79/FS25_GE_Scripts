# Add a preplaced placeable

[Deutsch](../../Workflows/AddPreplacedPlaceable.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

Create a permanent Scenegraph object and its matching `isPreplaced` entry in `placeables.xml`.

## Reference or import

| Command | Result | When to use it |
|---|---|---|
| **Add Placeable (Reference)** | Links to the source I3D outside your map I3D. | Keep a shared base-game or map asset. |
| **Add Placeable (Import)** | Copies the geometry into your map I3D. | Edit geometry independently of its source. |

Both create permanent `preplaced_*` objects.

## Requirements

Identify the target transform group, choose a definition from the current map or base game and make sure you can save the map afterwards.

## Create the object

1. Select exactly one target group in the Scenegraph.
2. Open **Placeables** and choose the reference or import command.
3. Verify the parent name and index path before confirming. If you selected part of a preplaced object, the toolkit can suggest its parent.
4. Choose the placeable XML and wait for placement.
5. For a barn with a configured fence, choose a variant below. Cancelling or closing discards the unfinished barn and its new node.
6. Wait for the object and fence choice to be written and selected. Inspect the result, then save the map in GE.

![Parent confirmation showing the automatically selected preplacedPlaceables group](../../images/13ConfirmPreplacedParent.jpg)

## What the toolkit creates

The toolkit creates a `preplaced_*` node with `Placeable.onCreate`, the official user attributes, a unique `uniqueId` and `boughtWithFarmlandOverwrite="true"`. It backs up the XML and adds `isPreplaced="true"`. If writing fails it removes the new node.

| Barn option | Result |
|---|---|
| **Standard fence** | Uses the sections and building anchors from `husbandry.fence`. Inner corners in the adjustable section snap to valid panel lengths while the preceding gate keeps its width and the anchors stay fixed. |
| **Start/end pieces** | Keeps fixed sections. The adjustable section gets a short piece at each anchor, using `panel#length × (2 − panels#maxScale)`. The resulting length can differ from `2 m`. |
| **Without fence** | Creates the barn without `husbandryFence.fence.segment` entries. |

**Start/end pieces** is an intermediate state. Join the ends and run **Validate Data** before launching FS25. `HUSBANDRY_FENCE_OPEN_STUBS` identifies the barn. An open fence may prevent creation of the animals’ walkable area.

## Save and verify

Check the parent, matching IDs in the node and XML and the `isPreplaced` flag. **Save Selected Changes** does not write a permanent node’s transform to XML. Save the map I3D in GE and reopen it to check that the object is recognised exactly once.

![The new rainBarrelPump reference shows PREPLACED READY with editable details](../../images/14AddedPreplaced.jpg)

Select the new root in the list. **PREPLACED READY** and the active details panel let you edit metadata immediately. Only the root carries the new XML ID. The model below `placeable` must not repeat it.

If the row shows **AMBIGUOUS**, run **Validate Data**. For an older import, **Remove duplicate model ID?** offers to remove the extra ID on the model. Check both node names and numbers. **No** leaves both nodes unchanged. **Yes** preserves the root ID and XML. Validate again, save the map in GE and reopen it. Repeat for any other affected objects. If there is no offer, inspect the reported nodes manually before editing.
