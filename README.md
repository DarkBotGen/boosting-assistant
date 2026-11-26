# Boosting Assistant

Standalone Bee Swarm Simulator red/mixed boosting utility built with the Atlas+ UI.

## Features

- **Movable Center-Screen Mini Buff Monitors (`106×22px`):** Three compact, individually draggable pills positioned cleanly around center screen using dual-layer tracking (`ReplicatedStorage.Gui.TileDisplay.BuffTile.GetBuffTile` + event-driven `TileGrid` watchers):
  - **Precision Monitor:** Stack count (`x10`) + exact remaining seconds (including `.1s` tenths under `10s`) with progress bar and smooth color transition (`Green → Yellow → Orange → Red` under `8s`).
  - **Super Smoothie Monitor:** Remaining `mm:ss` / seconds + color shift (`Green → Yellow → Orange → Red`).
  - **Pepper Patch Field Boost Monitor:** Field boost stack count (`x4`) + remaining timer, distinguishing yellow Field Boost tiles from cyan Field Winds tiles.
  - Supports **Lock HUD Positions**, **Hide When Inactive**, and **Reset HUD Positions**, with dragged offsets saved to config.
- **Auto Face Flames (`BodyGyro` + Optimal Refresh Tuning):** Shift Lock–compatible (`Humanoid.AutoRotate` suppression + post-camera `BindToRenderStep`) Y-axis yaw facing (`MaxTorque = (0, inf, 0)`) with expanded **`Refresh Age` (`1.0–9.0s`)**, automatic **`Flame Fuel Bonus` (`0.0–4.0s`)**, live **Observed Normal-Flame Lifespan** calibration (excluding Dark Flames), `Prioritize Expiring Flames`, `Only Face When Ready`, and `Smart Auto Dig (Refresh Sync)`.
- **Atlas+ WalkSpeed:** Fixed and dynamic walkspeed modes up to `90` while preserving external speed boosts.
- **Ultra-Optimized FPS Suite (`World / Performance`):**
  - One-click **Ultra FPS Mode (Boost)** toggles **Hide Field Balloons**, **Hide Other Players**, **Hide Honey Tokens** (`CollectiblesAnimator.Spawn` culling + existing collectible hiding while keeping bee ability & rare tokens visible), **Hide Decorations**, **Low Graphics / Anti-Lag** (shadows, fog, IBL, Atmosphere, `Clouds`, PostEffects, Terrain, `Level01`, `PollenPopUps`, SmoothPlastic parts, static scenery `Decal`/`Texture`/emitter hiding), **Hide Bees**, **Filter Particles (Keep Boost FX)**, **Hide Flowers**, **Skip Pickup Anim** (`CollectiblesAnimator.AnimateCollect`), and **Hide Player Amulets** (`LocalAmulets.CreatePlayerAmulets` + character amulets) — all 100% reversible.

## Flame Duration Reference (Bee Swarm Simulator)

- **Base Flame:** `4s`
- **Gifted Spicy Bee Hive Bonus (`+25%`):** `5s`
- **Flame Fuel Buff (`+50%`):** `~7–7.5s`
- **Dark Scythe Swing Time:** `0.5s` (hitting a flame turns it into a Dark Flame and resets its duration). Default tuning uses **`4.2s` Refresh Age + `2.0s` Flame Fuel Bonus** (`~0.7–0.8s` margin before burnout), and displays live measured normal-flame lifespan so you can tighten or loosen for your ping.

> Offline compilation, static analysis (`luau-analyze`), unit tests, and headless E2E verification pass. Live in-game Roblox behavior has not been verified yet.
