---
name: fs25-powershell-archive-safety
description: Implement or review FS25 PowerShell ZIP helpers, recursive map dependencies, safe replacement and WhatIf behaviour.
---

# fs25-powershell-archive-safety

Run from FS25_GE_Scripts. Inspect wrappers without launching external tools.

## Inputs

1. Read `PowerShell/docs/HelperSkripts.md`, repository rules, and the closest existing helper.
2. Identify source, dependency, and output-folder parameter types; read the affected callers before moving scripts.
3. Establish whether the archive is a map (`/modDesc/maps/map`) and, for dependency extraction, the intended ZIP lookup directory.

## Procedure

1. Target Windows PowerShell 5.1; keep PS1 files UTF-8 with BOM/CRLF and Markdown UTF-8 without BOM/CRLF.
2. Read `modDesc.xml` from each ZIP. For recursive map dependencies, resolve `/modDesc/dependencies/dependency` by a ZIP whose basename equals the mod ID; reject missing or ambiguous matches before changing output.
3. Validate every archive entry's normalized destination remains under the target root; reject traversal such as `../escape.txt`.
4. Use a verified local staging area outside repositories and OneDrive. Reject linked destinations and duplicate normalized names. Replace an existing target only after every required archive has successfully extracted. Implement `SupportsShouldProcess` so `-WhatIf` creates no output directory.
5. For package replacement, create the ZIP and optional SHA-256 at unique temporary paths, verify them, then replace the existing target with `System.IO.File.Replace`; keep exchange backups until both replacements succeed, then clean them up. On any failure, leave existing package/checksum untouched. Without `-CreateChecksum`, delete an old checksum only after the ZIP swap succeeds.
6. If reorganizing helpers, use `Commands` for invocation, `Helpers` for implementation, and `Tests` for tests. Update `$PSScriptRoot`, `$PSCommandPath`, default output paths, `PowerShell/README.md`, and external wrappers that intentionally reference the layout.
7. Before a requested commit, parse each changed script under PowerShell 5.1; run focused synthetic tests and `./PowerShell/Tests/Test-ModPlaceableToolkitReferences.ps1` when the repository layout changed. Check old paths, encoding/CRLF, `git diff`, staged scope, and `git diff --cached --check`. Push only when requested.

## Efficiency plan

- Start from the documented helper and its closest sibling; reuse its safety primitives instead of rediscovering archive semantics.
- Use synthetic ZIP fixtures for direct and recursive dependencies, non-maps, missing/ambiguous dependencies, traversal, replacement, and `-WhatIf`.
- Stop short of claiming a real-map acceptance unless an actual map was tested.

## Pitfalls and fixes

- A target vanishes after a failed archive -> extraction deleted it first; stage into a temporary directory and swap only after success.
- `ExistingPackageSurvived=False` after a failed `-Force` rebuild -> package/checksum was deleted before the replacement was complete; build and verify temporary outputs, then use `System.IO.File.Replace`.
- `New-FS25ModPackage.ps1` appears to create a wrong nested folder -> a ZIP file was supplied as `-OutputFolderPath`; check the documented parameter type.
- A moved helper works alone but callers fail -> a relative path or default output root was not updated; inspect `$PSScriptRoot`, `$PSCommandPath`, and wrapper target existence.
- `git diff --no-index` exits 1 for a new file -> this can mean an expected difference, not a content error.

## Verification checklist

- PowerShell 5.1 parser passes for every changed script.
- Synthetic tests cover the helper's destructive boundaries and `-WhatIf`.
- ZIP traversal is rejected and an existing target survives failed extraction.
- Moved scripts, documentation, and intentional wrappers resolve to existing targets.
- Encoding, CRLF, `git diff --check`, staged scope, and `git diff --cached --check` pass before any approved commit.
