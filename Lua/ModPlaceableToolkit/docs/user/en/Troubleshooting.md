# Troubleshooting ModPlaceableToolkit

[Deutsch](../Troubleshooting.md) · [Getting started](GettingStarted.md) · [Workflows](Workflows.md)

Start with the symptom below. For normal operation see the [interface guide](UserInterface.md) and [workflows](Workflows.md).

## Diagnose an unfamiliar problem

1. Record your last action and the full status message.
2. Check the GE console for `[MPT]` messages.
3. Verify **Map placeables XML**, **Mods Folder** and **Backup folder**.
4. Choose **Validate Data**. The scan is read-only. Repairs are separate decisions.
5. Save or deliberately discard pending edits before **Reload XML Data**.
6. Review the affected XML and map I3D in Git.

Investigate a failed write before retrying. Repeated attempts can produce extra backups and obscure the cause.

![Add Mod Placeable failed because missingWell.i3d could not be resolved. The dialog lists the paths checked.](../images/11MissingI3D.jpg)

## Read the tree status

| Status | Meaning and next step |
|---|---|
| **READY** | The preview or permanent object is available. If details are locked, check the selected root and its identity. |
| **AMBIGUOUS** | Multiple nodes share the ID. Metadata editing is locked. |
| **NOT LOADED** | The XML entry exists but no preview is loaded. Check the files and use **Retry Selected Preview** if you need it. |
| **MISSING ID** | Use **Add Missing Unique IDs**, then validate again. |
| **ERROR** | Run **Validate Data** and inspect the console for duplicate IDs, missing mods or XML and invalid segments. |

Yellow and red rows stay visible so you can find the affected entry.

## Startup and loading

### No toolkit window

Check [installation](GettingStarted.md#requirements-and-installation), editor compatibility and the console for Lua errors or missing modules. Run `ModPlaceableToolkit.lua` through **Scripts**. Keep the complete `ModPlaceableToolkit` folder, including `MPTModules` and `l10n`, together.

### Progress seems stuck

GE loads previews, dynamic parts and barn fences in stages on the main thread. Large maps can take time. As long as progress or console output changes, let loading continue. If it stops, record the last phase, check the last `[MPT]` messages and inspect the last object’s source file. Only close GE when it no longer responds.

### Unexpected settings or position

Check the bold map name first. Layout settings are map-specific. Use **Advanced → Reset Window Size** if you can reach the window. Scenegraph selection does not switch tabs.

## Missing or incorrect map XML

Check the map entry in `modDesc.xml` and the existence of the referenced file. Use **Browse XML** to switch to the correct `placeables.xml`. Editing the path alone does not reload the file. Confirm a [standalone copy](GettingStarted.md#open-a-standalone-working-copy) without a descriptor only for the current session. Open another map’s XML with its own map. Use **Import Savegame** for saved games.

## Missing mod, XML or I3D

### MISSING_MOD or missing ZIP

Set **Mods Folder** to the shared parent, for example `D:/FS25/Mods/` containing `FS25_ModA/` and `FS25_ModB.zip`. Selecting `D:/FS25/Mods/FS25_ModA/` points one level too deep. Folder names and ZIP names without `.zip` must match the mod name in the XML.

### The mod exists but loading fails

The toolkit resolves absolute paths, `$moddir$`, `$mapdir$`, `$data`, `$dataS` and relative paths, following `parentFile` chains recursively.

1. Read the exact status, dialog and console messages. Check each candidate path.
2. Check extraction, folder names, case, directory structure and the I3D `filename` in the placeable XML.
3. Check for missing parents and loops in `parentFile` references. Make sure map files have not been classified as base-game or external mod files.
4. Correct the source before **Retry Selected Preview**. Both XML and I3D must load. Reload all data when the map XML itself has changed.

## Changes appear to be missing

- **Save Selected Changes** can legitimately report no XML change if the transform or metadata already matches, only an unsupported property changed or a permanent node moved.
- **Update Fence Preview** refreshes geometry. Use **Save Selected Changes** or **Save All Changes** to persist points.
- If permanent moves, additions, conversions or deletions disappear after reopening, check whether you saved the map I3D in GE.

## XML writes and backups

### File locked or read-only

Stop retrying. Check for exclusive access, file attributes, write permissions on the map and backup directories and locks from synchronisation, security or backup software. Make a separate copy before manual changes.

### Backup failed or Could not copy source XML

The toolkit stops the write if it cannot make a backup. Check that the destination exists, is writable, has free space and is on an available drive. The default is the active XML directory.

### Map placeables XML changed while the backup was created

Another process changed the file between validation and writing. Pause the other writer, inspect the Git diff, reload the XML and repeat your intended edit against the new version.

### Restore a backup

The toolkit retains its ten newest backups per backup directory. Close the toolkit or GE. Keep a separate copy of the current XML. Compare timestamps and Git changes to select `placeables_bak_<timestamp>.xml`. Copy it back as the map’s active `placeables.xml`, reopen the map and run **Validate Data**.

## ID errors

| Message | Action |
|---|---|
| `MISSING ID` or `MISSING_UNIQUE_ID` | Choose **Advanced → Add Missing Unique IDs**, verify the count and confirm. Save the map and validate again. Create a fresh savegame before importing. |
| `DUPLICATE_UNIQUE_ID` | Several entries use the same full value. Adding missing IDs cannot fix this. Compare the entries and correct only the wrong identity. |
| `DUPLICATE_UNIQUE_ID_IDENTITY` | Different generated IDs share the last 32 hash characters. Conversion and savegame import cannot distinguish them. |

Trace each ID through XML, Scenegraph and savegame before changing it. Regenerating IDs can break these associations.

## Preplaced Scenegraph and XML disagree

| Message | Action |
|---|---|
| `PREPLACED_XML_WITHOUT_SCENE` | The `isPreplaced` entry lacks geometry and transform. The offered repair backs up and removes the orphan record. |
| `PREPLACED_SCENE_WITHOUT_XML` | Rebuild the XML from the node ID and supported attributes, or remove the node. |
| `PREPLACED_SCENE_MISSING_UNIQUE_ID` | Restore a reliable identity manually. |
| `DUPLICATE_PREPLACED_SCENE_UNIQUE_ID` | Resolve nodes sharing the same ID manually. |

![Repair prompt for a garden well that has no matching XML entry](../images/06PreplacedRepair.jpg)

**In the pictured prompt, Yes creates the record and No deletes the object and all its children.** Read each repair separately. Save the map after changing the Scenegraph, reload XML and validate again.

`AMBIGUOUS_PREPLACED_NODE` identifies conflicting nodes by name and node ID. See [repairing a duplicate model ID](Workflows/AddPreplacedPlaceable.md#save-and-verify). In the **Remove duplicate model ID?** dialog, **No** cancels the repair. Two independent placeables with the same ID require manual correction.

## Savegame import fails

- Missing map IDs require a repair, map save and a new savegame. For missing savegame IDs, use a suitable fresh save.
- Resolve duplicate IDs or matching generated identity hashes and recheck both files.
- No overlap can mean a different map, an older version or regenerated IDs. Stop until you can confirm the origin.
- Resolve preplaced mismatches first. The toolkit rechecks them immediately before writing.
- Repeating a completed [import](Workflows/ImportSavegamePlaceables.md) should change nothing, with no extra backup or dependency rewrite.

## Fence problems

### A transform resets or a point is locked

Scaling, X/Z tilt, changed gate width, distorted connections, invalid whole-fence moves and protected barn transforms revert. Valid translation and Y rotation can survive correction of another component.

Do not force a `[LOCKED]` point to move. Check neighbouring segments, gates, anchors and console output. Record the XML sequence if a valid structure appears locked unexpectedly.

### Ends do not snap

Move a boundary point within 0.5 m horizontally of exactly one valid `end → start` connection. The operation requires a supported regular fence or eligible gate of the same series. Branches, `start → start`, `end → end`, independent single gates and existing gaps without movement do not auto-connect.

### A gate cannot be inserted

Select a suitable point with an adjacent segment at least as long as the rigid gate. Check the design or whether it can form a separate fence. Barn gates must use that barn’s design. Changing Scenegraph selection while the non-modal picker is open cancels insertion.

### A structural action is unavailable

Use an editable point for **Insert Segment at Point**. If a gate is selected, a neighbouring regular panel must be available to split. **Insert Gate at Point** requires a suitable point. **Reverse Fence Section** needs a directed regular section. **Open/Close Fence at Point** needs a supported regular joint. **Delete Segment at Point** accepts a point, gate or entire section. Some barn and gate joints are protected. See [Edit fences](Workflows/EditFences.md).

## Dependencies look wrong

Run **Advanced → Update Dependencies**. The toolkit checks external mods in `placeables.xml` and adjacent `vehicles.xml`, adds missing dependencies, removes duplicates and the map's own ID and retains unknown entries. Check both files before removing a mod still needed by another object or vehicle.

## Previews remain before release

Save intended changes, choose **Clear All Previews** and review pending edits. Check `ModPlaceableToolkit_Temporary` and remaining `mptPreview_*` nodes, then run **Validate Data**. Permanent `preplaced_*` objects should remain. See [Prepare for release](Workflows/PrepareMapRelease.md).

## Collect evidence

Record GE and toolkit versions or commit, map and object type, last action, full status or dialog text, consecutive `[MPT]` lines, relevant XML including `uniqueId`, `filename` and child tags, the unexpected Git diff and whether you saved the I3D. Remove private paths and unrelated personal information before sharing. Preserve IDs, segment indices and relevant filenames within the diagnostic excerpt.
