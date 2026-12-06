# Gram Marks: notes for Claude

Jonathan is not technical: keep reports short and plain. Same family as Gram Frames, Gram Combat, Gram Trinkets and Gram Power: same look (dark grey, thin black borders, Expressway, pink ff4fa3). He wants this one minimal and lightweight. The settings kit in `GramMarks/Options.lua` is copied from Gram Trinkets.

Marking is protected on the modern client: it goes through the secure button `GramMarksButton` (type "macro", macrotext "/tm [@mouseover,exists] N"; registered for AnyUp+AnyDown, the snippet only advances on down), bound with SetOverrideBindingClick. Default mode "wheel": the press runs "/target [@mouseover,exists]" and the snippet shows `GramMarksWheel` at "$cursor" (RegisterAutoHide); wheel buttons are macro "/tm [@target] N" and hide the wheel in a post-snippet. Mode "cycle": the snippet so it works in combat. Bindings and attributes can only change out of combat (`ns.pending`).

## Test before every push
`texlua tools/test.lua` from the repo root. It must say ALL PASSED.

## Every build / release
1. Bump `## Version:` in `GramMarks/GramMarks.toc`, `ns.version` in `GramMarks/Core.lua`, the `Version` line in `README.md`. Add a `CHANGELOG.md` entry.
2. Rebuild the zip: `rm -f GramMarks.zip && zip -qr GramMarks.zip GramMarks -x '*.ttf' '*.otf' '*Expressway*'`.
3. Commit as `Jon <jonathan.wehman@gmail.com>`, push to main, check the live zip.
4. Upload the new file to CurseForge (project 1856465, created Dec 2026, category Combat; no upload workflow yet).
