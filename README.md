# Kopfschuss Verboten (Headshot Forbidden)

**Hit the apple, not the head.** A 3D archery game made with **Godot 4.6** that you can play on PC with mouse and keyboard, or in **VR on Meta Quest** (OpenXR, PCVR over Quest Link). A man stands in a low-poly forest with an apple on his head. Your job is to shoot the apple off. A body hit hurts him and costs you points, and a headshot ends the game instantly.

Team project for the *INF303 Software Engineering* course (Otto-von-Guericke-Universität Magdeburg / Turkish-German University). The in-game interface is in German.

![VR gameplay](docs/screenshots/vr-gameplay.jpg)

| Main menu | Options | Round complete |
|:---:|:---:|:---:|
| <img src="docs/screenshots/main-menu.jpg" width="280"> | <img src="docs/screenshots/options.jpg" width="280"> | <img src="docs/screenshots/round-complete.jpg" width="280"> |

## Gameplay

- **3 rounds.** Each round the apple gets smaller (100 % → 72 % → 50 %) and the man stands further away.
- **Scoring.**

  | Hit | Effect |
  |---|---|
  | Apple | +1000 × round number, round complete |
  | Floating targets (orbs) | +150 and more, the further away the more points |
  | Body | 25–30 % damage and a point penalty |
  | Arm / leg | 15–20 % damage and a smaller penalty |
  | **Head** | **Instant game over** |

- **Losing.** The game ends on a headshot, when the man's health reaches 0, or when you run out of arrows. Clearing a round gives you 2 extra arrows (up to 5).
- **Options.** Number of arrows, apple size, and shooting distance (five presets from *very short* to *very long*).
- The best score is saved between sessions.

## Features

- **Arrow physics.** Arrows are `RigidBody3D`s that turn to face their direction of flight, so they follow a realistic arc. Continuous collision detection stops fast arrows from passing through thin objects. On impact the arrow sticks: it is frozen and reparented to whatever it hit, so it stays in a moving target. Arrows stuck in the ground are aligned to the surface with a raycast.
- **Hit zones.** Separate hitboxes for apple, head, body and limbs, each with its own damage and score rules. Collision layers keep arrows, environment and targets apart.
- **Charged shots.** Holding the button charges the shot. Speed follows a quadratic curve, so a full draw is much stronger than a half draw. On PC the aim direction is smoothed over the last few frames.
- **VR bow and arrow.** The left controller holds the bow, and the right controller draws the arrow with the grip button. Draw distance sets the arrow speed, and a procedurally generated draw sound gets stronger the further you pull.
- **VR interface.** Menus, pause screen and results are rendered onto 3D panels that you control with a controller ray and the trigger. The HUD (health, arrows, round, score) floats in front of the player and re-centres itself when you look away for a few seconds.
- **One codebase for PC and VR.** The game checks whether an XR session is active and switches input, HUD and menus accordingly.
- **Game state.** A `GameManager` autoload holds rounds, score, arrows, options and the high score (`user://highscore.json`) across scene reloads.
- **Environment.** The forest is generated from the Kenney Nature Kit, and moving glowing orbs act as bonus targets.

## Requirements

- Godot 4.6 or newer
- Windows, macOS or Linux for PC mode
- Optional for VR mode: Windows PC, Meta Quest headset, Meta Quest Link / Meta Horizon Link, a compatible link cable, OpenXR enabled in Godot

## How to run in PC mode

1. Clone or download this repository.
2. In Godot, click **Import** and select `project.godot`.
3. Disable OpenXR: `Project > Project Settings > XR > OpenXR > Enabled = Off`.
4. Press **Play**.

The game starts in the main menu. Use the mouse to interact with the menu and to aim and shoot.

## How to run in VR mode

VR mode is intended for Windows PCVR with Meta Quest Link / Meta Horizon Link ([setup guide](https://www.meta.com/de-de/help/quest/1517439565442928/)).

1. Connect the headset to the PC with the link cable.
2. Put on the headset and allow the connection.
3. Start Meta Horizon Link / Meta Quest Link on the PC if it isn't already running.
4. Open the project in Godot and enable OpenXR: `Project > Project Settings > XR > OpenXR > Enabled = On`.
5. Press **Play**. The game opens directly in the headset.

If no headset is connected or OpenXR isn't available, Godot may show an OpenXR warning and start in normal mode.

**Renderer:** The project was tested with the `Compatibility` renderer. If the scene looks different or VR display issues occur, select `Compatibility` in the renderer menu at the top right of the Godot editor.

**macOS:** Disable OpenXR and play in PC mode. VR mode isn't supported on macOS.

## Controls

| Action | PC | VR |
|---|---|---|
| Aim | Mouse movement | Point the bow (left controller) |
| Charge and shoot | Hold and release left mouse button / Space | Hold and release right grip |
| Menu interaction | Mouse | Right controller ray + trigger |
| Pause | ESC | B / Y button |

## Project structure

| File | Purpose |
|---|---|
| `Game_Manager.gd` | Autoload: rounds, scoring, arrows, options, HUD, result screens, high score |
| `Arrow.gd` / `arrow.tscn` | Arrow flight, hit detection, sticking, impact sounds and effects |
| `Shooter.gd` | PC aiming and charged shot |
| `PlayerTest.gd` | VR player: controller tracking, bow and arrow, VR menus and HUD |
| `VRMenuInputBridge.gd`, `VRHudPanel.gd`, `VRResultPanel.gd` | VR controller ray input and 3D UI panels |
| `AppleArea.gd`, `BodyArea.gd`, `Target_Man.gd` | Hit zones and the target character |
| `DynamicTarget.gd`, `DynamicTargetSpawner.gd` | Moving bonus targets |
| `EnvironmentSpawner.gd` | Forest generation from the Kenney Nature Kit |
| `main_menu.gd` | Main menu and options |

## My contribution

I added the VR version of the game: Quest Link support, controller tracking, the VR bow-and-arrow mechanic, ray-based VR menus, pause screen and HUD, and support for Meta Quest. I also worked on arrow sticking, the pause menu, arrow count and the moving bonus targets.

## Team

Developed together with İlsu Yüksel, Mert Duyar and [aemref](https://github.com/aemref).

## Credits

- Environment models: [Kenney Nature Kit](https://kenney.nl/assets/nature-kit) (CC0)
- Sound effects: Pixabay (arrow swish and impact sounds)
