# Delete a placeable

[Deutsch](../../Workflows/DeletePlaceable.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

Deleting removes the entire XML entry. For a preplaced object it also removes the real Scenegraph node and all its children.

## Before deleting

Check that the entry has a unique `uniqueId`, that the selected root or child maps unambiguously to the intended object and that you have reviewed other pending edits.

**AMBIGUOUS** blocks deletion. Even a model without `onCreate` can repeat its root’s ID. Run [Validate Data](ValidateAndRepairData.md) to resolve the conflict. The toolkit checks the target again after confirmation and just before writing.

## Confirm the object

1. Select the placeable in the tree.
2. Choose **Placeables → Delete Selected Object**.
3. Compare the name, `uniqueId` and XML index. Read any additional warning about Scenegraph deletion.
4. Confirm only if all three identify the correct object.

![Delete confirmation showing the pump name, ID, XML index and backup notice](../../images/08DeleteConfirmation.jpg)

The toolkit backs up the XML, removes the identified subtree and checks the structure of the remaining entries.

## What changes

Only the affected preview and its helpers are removed. Other previews keep their unsaved transforms. The toolkit remaps shifted XML indices by `uniqueId` and selects the next visible item, or the previous one if necessary. A mod dependency is removed only when no other placeable or vehicle uses it.

## After deletion

1. Save the map in GE after deleting a preplaced object. Otherwise the node can reappear when you reopen the scene even though the XML entry is gone.
2. Run **Validate Data** if needed.
3. Check `placeables.xml`, `modDesc.xml` and the map I3D in Git.
4. Reopen or test the map in game if the object had dependencies or OnCreate functions.
