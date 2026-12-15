Dot World 0.5.0 — Linux early prototype

Run ./DotWorld.sh (or launch Play in the itch desktop app).
A standalone Godot game; no browser is used to draw the game.

Choose Desktop widget for a compact live view of
the same world, Dot, chat and save. Pin keeps it above other windows;
World expands it, Hide uses the tray, and Dress up opens the full creator.
The tray menu and desktop launcher's Widget action can open this mode too.
Command-line launch: ./DotWorld.sh -- --widget
There is no hosted Dot World server or developer VPS connection.

Controls: WASD/arrows move outside; Shift runs; click to walk/use;
E interacts; Space bounces. Right or middle mouse drag rotates the camera;
wheel zooms. Inside: WASD and floor clicks move; click furniture to use it.
Menus keep your current room/world behind them.

Linux desktop dependencies: a systemd user session, flock, Python 3, python-dbus, PyGObject/GdkPixbuf.

Actual Dot connection: Open Connect for one-time private account pairing.
The game uses native outbound OpenAI Secure MCP Tunnels + MCP Events.
After pairing, type and receive replies/actions in the game without opening
ChatGPT for each message. Use YOUR own eligible account, private device
tunnel and restricted runtime key (Tunnels Read + Use). No Linux helper,
mail account, shared Dot account or developer-hosted server is required.
Desktop may save the connection encrypted with a passphrase of at least
16 characters; unlock it once per game session.
Setup: https://github.com/HelloSpaghettiBot/DotWorld/blob/codex/dot-world-activity/docs/LOCAL_DOT_CONNECTION.md

This is a private-device beta, not a public zero-setup ChatGPT login.
Actual Linux and independent Android reply/action receipts were verified.
The legacy visible-app bridge is hidden behind a development flag.

Actual Dot activity: when Dot reports a real task through local DotLink,
its avatar reads, types/builds, writes, waits or celebrates. Reports expire
after 3 minutes without a heartbeat. Local exploration fills the gaps;
it does not claim private ChatGPT-wide activity or grant work rewards.

Saves: the installed source build uses .data/native in its project;
a portable copy uses the adjacent dotworld-data directory. Back this up
before updating. Never upload that directory, conversation files or keys.
Closing hides to the tray when available; use the tray menu to quit.

New: graphical trail atlas, six landmarks, three neighbor requests, camp rest,
four-lantern outdoor puzzle, earned decorations and an original three-court
Prism Isles puzzle world. Use Trails & requests to begin; meet the NPCs
to accept/complete requests. Level 2 opens the Prism Isles portal.
In Prism Isles, turn numbered prisms to light all nine; each switch flips
itself and its orthogonal neighbors. Guide pedestals offer free hints.
Light each court to form the next bridge, then claim the Star Vault.

Playable: home, care, free starter customization, outdoor exploration,
visible gathering, cooking, starter puzzles/battles, memory, gardening
and achievements. Multiplayer, hosted sync, rich adventure regions
and the Android home-screen widget are unfinished. Physical Android testing
is pending. Linux x86_64 tested on KDE/NVIDIA;
other desktop setups and bridge layouts are not yet verified.

Third-party art and engine license notices are included in licenses/.
Quaternius, Voxel Core Lab and KayKit Dungeon Free 1.1 art used here is CC0.
This is an unofficial community project, not an OpenAI product.
