# Playing on a Steam Deck

The game runs natively on the Deck (it's a Linux PC), no Proton needed.

## Get the build
Either use a ready-made build (`WrestlingFighter.x86_64`), or make one:
1. Copy `export_presets.example.cfg` to `export_presets.cfg` (or, if you
   already have an `export_presets.cfg` for Android, paste the
   `[preset.1]` and `[preset.1.options]` sections from the example into it,
   renumbered if needed).
2. In Godot, **Project > Export**, pick **Steam Deck (Linux)**, then
   **Export Project** (install the export templates first if Godot asks).
   It makes one file, `build/steamdeck/WrestlingFighter.x86_64`, with the
   game data inside it.

## Put it on the Deck
1. Hold the power button and pick **Switch to Desktop**.
2. Copy `WrestlingFighter.x86_64` onto the Deck, for example into
   `Home/Games/` (with a USB stick, or download it in the Deck's browser and
   unzip it).
3. In the file manager (Dolphin), right-click it, **Properties >
   Permissions**, tick **Is executable**.
4. Right-click it again and pick **Add to Steam**. (Or in Steam: **Games >
   Add a Non-Steam Game to My Library > Browse**, set the file type to "All
   files" and pick it.)
5. Double-click **Return to Gaming Mode** on the desktop. The game is in your
   library under **Non-Steam**.

## On the Deck
- The built-in controls work as an Xbox controller (A/B/X/Y prompts). Leave
  the controller layout on Steam's default **Gamepad** template.
- The Deck build starts full screen with Medium graphics, and the touch
  buttons stay hidden (the Deck has real buttons). All of that can be changed
  in **Settings**.
- The screen is 16:10 and the game is made for 16:9, so on the Deck the
  game fills the screen and shows a little more of the arena instead of
  black bars.
- Saves go to `~/.local/share/godot/app_userdata/Wrestling Platform Fighter HD-2D/` on
  the Deck.
