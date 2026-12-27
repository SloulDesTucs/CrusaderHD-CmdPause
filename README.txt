================================================================================
                    CrusaderHD - CmdPause - README
================================================================================
TABLE OF CONTENTS

 No. | Section
-----+-------------------------------------------------
 1 | FEATURES
 a |----- Tactical pause and command input
 b |----- Controls and hotkeys
 c |----- Game detection and launcher
 d |----- Other details
 2 | INSTALLATION INSTRUCTIONS
 3 | OVERVIEW & HOW TO USE
 a |----- Launcher and game selection
 b |----- Tactical pause, reports, and digging
 c |----- Controls and profiles
 d |----- Typing mode
 4 | COMPATIBILITY & TROUBLESHOOTING
 5 | CREDITS, RIGHTS & DISCLAIMER
 6 | Licenses


--------------------------------------------------------------------------------
1. FEATURES
--------------------------------------------------------------------------------
 a |----- Tactical pause and command input
- Pause and resume Stronghold Crusader HD or Stronghold Crusader Extreme HD.
- Issue supported keyboard and placement commands while the game is paused.
- Simulation updates remain paused while you issue commands.

 b |----- Controls and hotkeys
- Customize the keyboard shortcuts from the launcher. Crusader and Extreme have
  separate profiles.
- The default pause key is Space. The default Flatten view key is B.
- Search the list, click a keybind to edit it, or click its cross to clear it.
- Resolve conflicts by swapping a keybind or reassigning it. Restore defaults
  resets the selected game's profile.
- Save applies pending profile changes. Cancel discards changes since the last save.
- Ctrl+Alt+F12 temporarily suspends custom hotkeys for typing; press it again to
  restore them. The shortcut is fixed and reserved.
- Custom hotkeys act only while the selected game is in the foreground.

 c |----- Game detection and launcher
- Automatically search saved paths, GOG registrations, Windows installation
  records, Steam libraries (including other drives), and common game folders.
- Select Crusader or Extreme from the game menu. The selected game controls the
  hotkey list and executable.
- Save & Play saves pending hotkey edits before starting the selected game.
- Manually browse for the installation folder if automatic detection does not
  find it. Both supported executables must be present in that folder.

 d |----- Other details
- Apply memory patches to the running game only. Installed game files are not
  modified.
- Check expected executable instructions before applying a patch.
- The background hotkey helper exits when the selected game closes.
- No AutoHotkey installation is required.


--------------------------------------------------------------------------------
2. INSTALLATION INSTRUCTIONS
--------------------------------------------------------------------------------
Step 1: Extract the complete ZIP file into a folder you can keep. The launcher
        and this Readme should appear at the archive root, with a support folder.
Step 2: Close any running Stronghold Crusader or Stronghold Crusader Extreme game.
Step 3: Open "CrusaderHD - CmdPause.exe".
Step 4: Allow the launcher to search for both game executables. If it does not
        find them, click "..." and select the folder containing both files.
Step 5: Select "Stronghold Crusader" or "Stronghold Crusader Extreme" from the
        game menu. Customize hotkeys if desired, then click "Save & Play".

Keep the support folder beside the launcher. Hotkey profiles are stored under
%LOCALAPPDATA%\StrongholdCrusaderTacticalPause and remain separate from the ZIP.


--------------------------------------------------------------------------------
3. OVERVIEW & HOW TO USE
--------------------------------------------------------------------------------
CrusaderHD - CmdPause is a portable launcher and tactical-pause utility for
Stronghold Crusader HD and Stronghold Crusader Extreme HD. It pauses the game
simulation while allowing supported commands and interface actions.

A- LAUNCHER AND GAME SELECTION
------------------------------
- Automatic detection checks a previously saved valid path first, then GOG
  registrations, Windows installed-program records, Steam libraries, and common
  game folders on fixed drives. Steam libraries on other drives are included.
- The selected game controls which executable and hotkey profile are used.
- If the game is not detected, click "..." and choose the directory containing
  both Stronghold Crusader.exe and Stronghold_Crusader_Extreme.exe.
- Click "Save & Play" to save pending hotkey edits and launch the selected game.
  The launcher applies its supported-build memory patch and starts the hotkey
  helper when that profile has custom bindings.
- Keep the support folder beside the launcher. The C# source and metadata are
  not required at runtime; retain the license when redistributing.

B- TACTICAL PAUSE, REPORTS, AND DIGGING
--------------------------------------
- Press Space by default to pause or resume. The pause key can be changed in the
  hotkey list. Use the selected game's profile.
- While paused, issue supported keyboard commands and construction placement
  commands. The pause patch keeps simulation updates held.
- To open the scribe's Reports panel or report pages while paused, click the
  scribe's book as usual.
- Dig moat placement preview and marking can be used while paused. The placement
  handler also serves other construction tools.
- The Reports and Dig changes were checked against both supported executables.
  Confirm their behavior in a live game after launching with this package.
- Mouse clicks and gestures are not remapped by the hotkey editor. The placement
  changes allow the game's own mouse controls to work while paused.

C- CONTROLS AND PROFILES
------------------------
- Crusader and Extreme maintain separate hotkey profiles. Choose the game in
  the launcher to display its list.
- Search by action or keybind. Click the keybind cell to record a new shortcut;
  click the cross in the Clear column to remove that row's keybind.
- If a key is already assigned, choose Swap to exchange the two bindings or
  Reassign to transfer the key and clear its previous assignment.
- "Reset selected" restores one action's default. "Restore defaults" resets the
  selected game's profile.
- Changes remain pending while switching between the two games. "Save" commits
  all edited profiles. "Cancel" discards edits made since the last save. Closing
  the launcher discards unsaved edits. "Save & Play" saves before launching.
- Default bindings: Space pauses, B flattens the landscape. B originally focused
  the Barracks, so Barracks focus is unbound in the defaults. Ctrl+B and Shift+B
  retain their original functions. Existing profiles are preserved until you
  use "Restore defaults" and save.
- Some game actions share a native shortcut. For example, a number key's group
  and rally-point uses share one binding. This list remaps keyboard shortcuts;
  it does not independently rebind every internal action. Mouse controls and
  modifier-only keys are not remapped.
- Profiles are saved in
  %LOCALAPPDATA%\StrongholdCrusaderTacticalPause\hotkeys-standard.xml and
  hotkeys-extreme.xml.

D- TYPING MODE
--------------
- Press Ctrl+Alt+F12 while the game is focused to suspend custom hotkeys for
  typing in chat or text fields. Press it again to restore custom hotkeys.
- The shortcut is fixed, reserved, and cannot be customized. The tray icon also
  provides "Toggle typing mode" and "Stop custom hotkeys".
- Typing mode does not activate automatically in text fields. Custom hotkeys
  operate only while the launched game has focus.


--------------------------------------------------------------------------------
4. COMPATIBILITY & TROUBLESHOOTING
--------------------------------------------------------------------------------
Requirements:
- Windows with Windows PowerShell and .NET Framework support.
- A supported Stronghold Crusader HD installation containing both executables.
- Extract the full archive and keep the support folder beside the launcher.

Notes:
- The launcher targets the supported GOG game builds. It checks expected code
  before patching and refuses an unrecognized executable. Other builds may not
  work even if automatic detection finds their installation.
- The game files are not permanently modified. Patches apply to the running
  process and disappear when the game closes.
- Reports and Dig placement changes have passed static checks against both
  executables. They still need live gameplay confirmation.
- Multiplayer use is unsupported.
- If the game runs as administrator, run the launcher at the same privilege level.
- If custom hotkeys stop responding, check typing mode and the selected profile.
  Restart the game through the launcher after saving new bindings.
- If the launcher rejects a build, report the executable version and SHA-256.
  Do not bypass its code checks.
- If automatic detection fails, use "..." to select the folder containing both
  executables. Unregistered portable installations may require manual browsing.

Removal:
Close the game and launcher, then delete the extracted CrusaderHD - CmdPause
folder. User hotkey profiles under %LOCALAPPDATA%\StrongholdCrusaderTacticalPause
are separate and can be removed separately if you no longer need them.


--------------------------------------------------------------------------------
5. CREDITS, RIGHTS & DISCLAIMER
--------------------------------------------------------------------------------
Mod author: Sloul Des Tucs

CREDITS
- OpenAI Codex: development assistance.
- Firefly Studios' official Stronghold Crusader HD manual: keyboard shortcut
  reference.

Stronghold Crusader and Stronghold Crusader Extreme are trademarks or property
of their respective rights holders. This unofficial fan-made utility is not
affiliated with or endorsed by Firefly Studios or GOG. The package contains no
game assets and requires a legally obtained game copy.

This modification is provided "AS IS", without warranty of any kind. Use it at
your own risk. The author is not responsible for lost data, damaged files, or
other issues resulting from use. Keep backups of custom hotkey profiles.


--------------------------------------------------------------------------------
6. Licenses
--------------------------------------------------------------------------------
The original launcher code is licensed under the MIT License in
"support\LICENSE.txt". Stronghold Crusader and Stronghold Crusader Extreme
remain the property of their respective rights holders.


--------------------------------------------------------------------------------
7. BUILDING FROM SOURCE
--------------------------------------------------------------------------------
Run .\build.ps1 in Windows PowerShell from the repository root. The script uses
the Windows .NET Framework C# compiler and creates the portable package in dist\.
The source is in support\. No game files are included or needed to compile.
Run the launcher from dist\ and keep its support folder beside it.

