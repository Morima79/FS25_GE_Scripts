# ModPlaceableToolkit interface

[Deutsch](../UserInterface.md) · [Getting started](GettingStarted.md) · [Workflows](Workflows.md)

The tree stays visible when you switch tabs. Use this page to identify controls and [Workflows](Workflows.md) for step-by-step instructions and checks.

## Editor language

The toolkit reads the editor language at startup for controls, dialogs, catalogue labels and messages. Restart the toolkit after switching languages. Keep `l10n/l10n_de.xml` and `l10n/l10n_en.xml` alongside the modules in the toolkit directory. Both guides use English screenshots. Names from game and mod data, XML identifiers, IDs and paths keep their original spelling.

## Main window

The map name at top left identifies the active project. The left sidebar keeps **Data** and **Save** above the **Placeables**, **Fence** and **Advanced** tabs. Paths, source filters, the tree and object details occupy the right side. The status bar summarises results. The toolkit remembers position, size, active tab and detail layout per map.

![Placeables with the selected farm shed, source filter, XML groups, comments and details](../images/01ToolkitOverview.jpg)

## Paths

| Field | Button | Purpose |
|---|---|---|
| **Map placeables XML** | **Browse XML** | Active file, normally resolved through `modDesc.xml`. You can also open a [standalone working copy](GettingStarted.md#open-a-standalone-working-copy) for this session. |
| **Mods Folder** | **Select Mod Folder** | Shared parent of ZIPs and unpacked mods supplying objects and fences. |
| **Backup folder** | **Backup Folder** | Destination for automatic XML backups. Defaults to the active XML directory. |

Use **Reload XML Data** after a manual path change. For a saved game, choose **Import Savegame** instead of opening its XML as your working file.

## Placeable details

Select a loaded object root with a unique ID in the tree or Scenegraph. Groups, multi-selection, child nodes and ambiguous targets lock the form. The integrated column stays 360 pixels wide. Extra width goes to the tree. Change its position under [Detail view](#detail-view).

![South pump details showing an explicit false value and a second override set to Not set](../images/19PlaceableDetails.jpg)

| Field | How to edit it |
|---|---|
| `boughtWithFarmlandOverwrite`, `canBeDeletedOverwrite` | **Not set** removes the attribute on save. **No (false)** and **Yes (true)** write explicit values. These are the only editable fields on fence and rice field roots. |
| `farmId` | Zero is preserved. Use `-1` to remove the value. |
| `displayName`, `nameL10nKey` | Set the displayed name or translation key. On preplaced objects these fields and the farm ID stay in XML. |
| `customImageFilename` | **Browse image** accepts DDS or PNG in the map mod or its uniquely identified source mod listed as a dependency. Paths start with `$mapdir$/` or `$moddir$ModName/`. Cancelling keeps the draft. **Remove image** marks the element for deletion unless unknown content prevents removal. |

An asterisk at load time indicates a difference between XML and Scenegraph. Check the user attributes. Save intended edits before **Reload XML Data**, which restores missing preplaced switches from XML. If a picture exists only in the I3D, a new career may show the default. Check the path and use **Save Selected Changes** to write it to XML along with other selection changes.

Changing selection keeps drafts. **Reset** drops the current draft. **Save metadata** writes just its fields and leaves transforms pending. For a new picture, browse and save metadata. **Save Selected Changes** and **Save All Changes** include matching drafts. At a fence root you can save metadata with moved points, but save it separately before merging fences.

For preplaced overrides and pictures, clear previews and save the I3D as well. If synchronisation is still pending after XML was written, repeat it before continuing.

### Unsaved placeable details

- **Save All Changes** includes pending preview edits. Before conversion or deletion, **Save metadata** writes only the affected draft.
- **Discard detail drafts** drops all detail drafts. **Discard detail draft** targets one object. Other edits may trigger another prompt.
- **Cancel** or closing the window stops the requested action and keeps the drafts.

## Sources

Choose **All**, **Basegame**, **Map**, **Fences** or a mod name. **Fences** includes regular fences and objects with husbandry fences. XML order is preserved. The header counts visible objects against the total.

If a selected mod disappears on reload, the filter returns to **All**. Selecting a hidden object in the Scenegraph also switches to **All** so the tree can follow.

## XML groups

**XML groups** appears beside **Sources** for marked maps. It starts off and is remembered per map. Expand or collapse sections with plus and minus. Filtering hides empty groups. Counts exclude comments and groups. Collapsed groups load on first expansion after rebuilding. Selecting a member in the Scenegraph expands its group.

A single-line `<!-- g:South farm -->` directly inside `<placeables>` starts a section. Each new marker starts another section even with the same name. End the final section with `<!-- g: -->` to leave later entries ungrouped. See the [XML example in German](../../techSpec/PlaceableGrouping.de.md#format).

Grouping follows XML order even for preplaced siblings. It leaves the GE hierarchy unchanged. FS25 does not copy group comments into savegames. If the closing marker is missing, **Groups inactive** appears. Check the console. The regular tree remains available.

### Edit groups

1. Save or discard pending object, fence and metadata edits. Select a group or object and choose **Groups…** beside the filter or **Advanced → Edit groups**. You can start without groups or with grouping off.
2. Choose an action from the table below.
3. Choose **Preview changes**. The list includes all sources in XML order, including filtered objects. A number identifies the group start and an asterisk marks changes. Use XML indices to distinguish identical names.
4. Review assignments and choose **Save** or **Cancel**. Preview again after any edit. The tree refreshes on save. Turn on **XML groups** to see sections.

| Action | Selection |
|---|---|
| **Create** | Enter a name. Mark the first ungrouped entry with **Set start** and the last with **Set end**, or use the two lists. |
| **Rename** or **Dissolve** | Identify the section by index. Dissolving keeps the objects. |
| **Split starting at entry** | Choose the second or a later member as the first entry of a new group. |
| **Adjust boundaries** | Move adjacent boundaries first to avoid overlaps. |

![Rename preview showing the change from Water supply to Farm pumps for one entry](../images/17GroupPreview.jpg)

Drag the edge to reveal longer names. Size and position are retained per map even on cancellation. New objects follow the closing marker. Removing a group’s last member leaves an empty section. A cross-group fence merge identifies the entry to remove and the surviving fence, which keeps its group. **No** cancels the whole save.

Avoid concurrent edits. Invalid boundaries block writes until you fix the markers and reload. Group editing stays read-only when GE cannot reproduce the XML byte for byte. If a draft becomes stale, compare it against the current state, cancel and reload.

### Reorder objects and comments

1. Enable **Comments** beside the count if needed. This setting persists per map. Free comments remain visible across source filters.
2. Select an object or comment and choose **Groups… → Action → Order**. Selecting a comment opens this mode directly. The list includes all sources and free comments, even hidden ones. **Before → After** shows the full selected text.
3. Use **Move up**, **Move down**, **Move to start** or **Move to end** within the section. Choose **Destination → Move** to append to a different section, including an empty one. Bracketed numbers distinguish names and ungrouped ranges.
4. Review highlighted rows. Positions include comments and can differ from placeable indices. Free comments move separately. Nested comments and fence segments stay with the object.
5. Continue, **Reset** the sequence, **Cancel** the draft or **Save** everything with one backup. Changed object indices trigger a preview rebuild. Reload XML before continuing if the rebuild fails.

### Edit comments

Use **Groups… → Action → Order** for free comments directly inside `<placeables>`. Use [group editing](#edit-groups) for markers.

![Order mode and the Edit comment dialog for a comment about equipment sheds](../images/18EditComment.jpg)

- **Insert before** and **Insert after** use the selected row’s section.
- **At destination end** works even without a selection, in an empty section or with an empty list.
- **Edit** opens the entire text. Omit `<!--` and `-->`. Spaces and line breaks matter. Empty or whitespace-only text, the reserved `g:` prefix, double hyphens, a trailing hyphen and invalid XML characters are rejected.
- **Delete** asks you to verify the section and text. The row remains marked **Deleted** until saved. Use **Restore** to undo.

**Apply to preview** changes the draft. You can move new comments immediately. **Reset** discards the dialog edits. **Save** writes the batch with one backup. Check multiline text if GE cannot reproduce the XML exactly.

## Placeable tree

Roots show XML index, type, status, name and path. For example:

```text
[012] [PLACEABLE] READY | machineBarn | $moddir$FS25_MachineBarn/placeables/machineBarn.xml
```

Types include **PLACEABLE**, **PREPLACED**, **FENCE**, **STALL** and **RICE FIELD**. Outside XML grouping, preplaced objects appear under their direct Scenegraph group. Fence and barn branches start collapsed. Expand a section to see points and whole gates such as `fencePoint_001_start` and `gate_002`. A `[LOCKED]` point cannot be moved directly or used as a normal editing point.

### Status and colours

| Status | Meaning |
|---|---|
| **READY** | The preview or permanent object is available. Detail editing also needs a unique match. |
| **AMBIGUOUS** | Multiple nodes share the ID. Metadata editing is locked. |
| **NOT LOADED** | The entry exists but its preview is absent, for example after clearing previews. |
| **MISSING ID** | The entry lacks a `uniqueId`, restricting matching and writes. |
| **ERROR** | Check for duplicate IDs, missing mods or XML, or invalid segments. |

Green indicates loaded objects, yellow warnings, red errors and blue selection or navigation. Fence controls and loaded regular fences are tan. Barn roots remain green with tan fence branches.

## Selection and camera

Selecting an object, preplaced group, section, point or gate selects its Scenegraph node. The reverse also works. Parents expand automatically. The toolkit tries to preserve selection during updates and selects new objects and gates after creation. Switching tabs preserves your selection and selecting an object does not switch tabs.

**Jump to** frames the object or preplaced group immediately when enabled. **Jump Fence Points** extends it to sections, points and gates and requires **Jump to**. Selection synchronisation works with both off.

![Fence endpoint selected in the expanded tree and framed in GE](../images/05FencePointSelection.jpg)

## Always available controls

| Command | Effect |
|---|---|
| **Reload XML Data** | Checks pending changes, rereads XML and rebuilds the tree and required previews. |
| **Validate Data** | Offers to save pending previews, rereads XML and runs a read-only scan. Repairs require separate decisions. |
| **Clear All Previews** | Offers to save pending changes and removes temporary previews while retaining real nodes. |
| **Save Selected Changes** | Saves supported edits for the selected placeable, barn fence, section or point. |
| **Save All Changes** | Writes detected object, metadata and fence changes together. |

The toolkit backs up XML before changes and avoids rewriting unchanged files.

## Placeables tab

| Command | Effect |
|---|---|
| **Add Mod Placeable** | Select a ZIP or unpacked XML. External ZIPs are copied into the mods folder first. |
| **Add Placeable (Reference)** | Add a permanent object linked to its source I3D. |
| **Add Placeable (Import)** | Embed the geometry in your map. |
| **Import Savegame** | Add missing entries with in-game configurations unavailable in direct placement. |
| **Retry Selected Preview** | Try loading a missing preview again. |
| **Convert Placeable** | Turn an eligible object into a permanent one. |
| **Delete Selected Object** | Confirm removal of the whole entry and any corresponding permanent node. Save the I3D after Scenegraph deletion. |

## Fence tab

![Gate selected with editing tools, automatic panel adjustment and both sets of coordinates](../images/03FenceTab.jpg)

**Auto-adjust panel length** starts enabled. **Insert New Fence** opens the design catalogue. **Insert New Fence Section** creates a separate run. Both start with one panel and select its endpoint.

**Insert Segment at Point** splits a regular panel, even beside a gate. **Insert Gate at Point** lists compatible gates. **Update Fence Preview** refreshes moved geometry without writing. **Reverse Fence Section** reverses direction. **Open/Close Fence at Point** initially opens a joint in the preview. **Delete Segment at Point** targets the selected element. Structural writes create backups. See [Edit fences](Workflows/EditFences.md).

## Advanced tab

![Advanced tab with detail layout, terrain tools, groups and diagnostics](../images/02AdvancedTab.jpg)

### Detail view

| Mode | Behaviour |
|---|---|
| **Automatic** | Default. At 1080 pixels wide or more the form is integrated. Narrower windows show a button instead. |
| **Integrated** | Details stay beside the tree. |
| **Separate window** | Click **Placeable details...** below the full-width tree and move the window to another monitor if desired. |

Changing modes takes effect immediately, preserves drafts and is remembered for this map. Drag an edge to resize.

### Tools

- **Level ground under object** adjusts ground below a gate or defined object areas after confirmation. **Undo terrain leveling** can reverse the last operation in this session if affected heights are unchanged.
- **Edit groups** opens the [group editor](#edit-groups).
- **Update Dependencies** checks mods referenced by `placeables.xml` and adjacent `vehicles.xml` against `modDesc.xml`.
- **Add Missing Unique IDs** backs up XML and fills missing IDs after confirmation.
- **Debug Draw** toggles visual diagnostics. **Reset Window Size** restores default size and position.

## Status and messages

The status bar normally counts entries, previews, errors and warnings. After an action it shows the outcome or error. Look for `[MPT]` in the GE console for technical details. Dialogs request decisions or report errors. See [Troubleshooting](Troubleshooting.md).
