# Kopfschuss Verboten
Kopfschuss Verboten is a Godot 4.6 project. The game can be played in normal PC mode with mouse and keyboard. It also contains optional OpenXR/PCVR support for Meta Quest Link / Meta Horizon Link on Windows.

## Requirements
- Godot 4.6 or newer
- Windows, macOS, or Linux for normal PC mode
- Optional for VR mode:
  - Windows PC
  - Meta Quest headset
  - Meta Quest Link / Meta Horizon Link
  - A compatible VR headset cable
  - OpenXR enabled in Godot

## How to Run the Game in PC Mode
1. Clone or download this repository.
2. Open Godot.
3. Click `Import`.
4. Select the `project.godot` file from this repository.
5. Open the project.
6. If you only want to play in normal PC mode, disable OpenXR:
   - Go to `Project > Project Settings > XR > OpenXR`
   - Set `Enabled` to `Off`
7. Press the Play button in Godot.

The game should start from the main menu. Use the mouse to interact with the menu and to aim/shoot in PC mode.

## How to Run the Game in VR Mode
VR mode is intended for Windows PCVR with Meta Quest Link / Meta Horizon Link.

Official setup guide:

[Meta Horizon Link setup guide](https://www.meta.com/de-de/help/quest/1517439565442928/?srsltid=AfmBOooArjPsHFZrAaeMjeSQlefNG4z7_nSAF48Wt_D_8RSokpsxGIU3)

1. Connect the Meta Quest headset to the Windows PC with the VR headset cable.
2. Put on the headset and confirm/allow the connection inside the headset.
3. Start Meta Horizon Link / Meta Quest Link on the PC if it is not already running.
4. Open the project in Godot.
5. Enable OpenXR:
   - Go to `Project > Project Settings > XR > OpenXR`
   - Set `Enabled` to `On`
6. Press the Play button in Godot.

After the headset connection is confirmed and OpenXR is enabled, starting the game from Godot should open it directly in VR.
If no headset is connected or OpenXR is not available, Godot may show an OpenXR warning and start in normal mode.

## Renderer Setting
The project was tested with the `Compatibility` renderer in Godot.  
If the scene looks different or VR display issues occur, select `Compatibility` from the renderer menu in the top-right corner of the Godot editor.

## Important Note for macOS
For macOS testing, OpenXR should be disabled:
`Project > Project Settings > XR > OpenXR > Enabled = Off`
The game can then be started and played in normal PC mode. The VR mode is not intended for macOS.

## Controls

### PC Mode
- Mouse movement: Aim
- Left mouse button / Space: Charge and shoot
- ESC: Pause menu

### VR Mode
- Right controller ray: Menu interaction
- Trigger: Select UI buttons/sliders
- Right grip: Draw and release arrow
- B/Y button: Pause menu
