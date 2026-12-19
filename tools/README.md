# tools

Test, capture and build helpers. None of them goes into the exported game.

**Mixamo animations are not in this repo.** To get them: sign in at mixamo.com, download the clips named in
`docs/MIXAMO_SHOPPING_LIST.md` (the file names are the clip names in the table at the top of `bake_mixamo.gd`) as FBX,
without skin, 30 fps, put them in one folder, then bake:

```
godot --headless --path . --script res://tools/bake_mixamo.gd -- --in "C:/path/to/your/fbx"
```

Without the baked file the game runs on the Universal and KayKit stand-in clips and says so once in the log.
