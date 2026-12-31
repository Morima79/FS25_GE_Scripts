# Prepare a map for release

[Deutsch](../../Workflows/PrepareMapRelease.md) · [Getting started](../GettingStarted.md) · [Workflows](../Workflows.md)

## Before you start

Finish intended object, metadata and fence edits. Back up the map or use version control. Verify the active `placeables.xml` and backup directory.

## Save changes

1. Choose **Save All Changes** and read the status bar and console.
2. Save the map in GE, especially after changing preplaced objects.
3. Review the Git diff.

## Remove temporary previews

Click **Clear All Previews**. With pending changes, **Yes** saves before clearing and **No** discards the edits and clears the previews. Check that `ModPlaceableToolkit_Temporary` or its previews have disappeared from the Scenegraph. Permanent `preplaced_*` objects stay in place.

## Validate the final state

1. Choose **Validate Data**. Check that no temporary previews are reported.
2. Resolve remaining XML, ID, dependency or preplaced inconsistencies.
3. Save the map again if repairs changed the Scenegraph. Review the final diff.

![Validation after clearing previews, with zero errors and zero warnings. Preplaced entries remain ready.](../../images/16ClearedPreviews.jpg)

## Final test

Close and reopen the map in GE. Start the toolkit, check automatic loading and run **Validate Data** again. Clear the newly loaded previews before the final save. Load the map in FS25 and test the affected objects, fences, gates and animal husbandries.

## Checklist

- [ ] All intended changes saved
- [ ] Map I3D saved
- [ ] Temporary previews removed
- [ ] No unexpected validation errors
- [ ] `placeables.xml` and `modDesc.xml` checked
- [ ] Git diff reviewed
- [ ] Map tested in game
