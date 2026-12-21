# CHAOS DRIVE 3D

**A 3D endless highway driving game focused on fast-paced traffic dodging, vehicle progression, and mobile-friendly racing.**

CHAOS DRIVE 3D challenges players to stay on the road, avoid traffic, collect rewards, and keep driving for as long as possible. Build your garage, take on missions, and race through changing environments.

## Features

- **Endless highway gameplay** — drive through continuously generated road sections and traffic.
- **Traffic and hazards** — navigate around moving vehicles and road obstacles.
- **Vehicle garage** — choose from a collection of player cars and customize your driving experience.
- **Progression and rewards** — collect coins, complete missions, and take on daily challenges.
- **Multiple environments** — drive through different world themes and weather conditions.
- **Mobile controls** — touch controls for steering, acceleration, braking, nitro, and pause.
- **Settings and tutorial** — in-game options and guidance for new players.

## Built With

- **Engine:** Godot 4.7.2
- **Language:** GDScript
- **Rendering:** Godot 3D (Forward+ project configuration; use a compatible renderer when targeting platforms that require it)

## Getting Started

1. Install [Godot 4.7.2](https://godotengine.org/download/).
2. Clone this repository, including its Git LFS files:
   ```bash
   git lfs install
   git clone https://github.com/Rayyankhaan/CHAOS-DRIVE-3D.git
   ```
3. Open Godot's Project Manager and import the cloned folder.
4. Open the project and allow Godot to scan/import its assets.
5. Run the project from the editor.

> **Git LFS:** The Android APK is stored using Git LFS. Make sure Git LFS is installed before cloning if you want to retrieve that build.

## Project Structure

| Path | Purpose |
| --- | --- |
| `assets/` | Game art, textures, and supporting assets |
| `cars/` | Vehicle resources |
| `cars_optimized/` | Optimized vehicle assets |
| `scenes/` | Godot scenes |
| `scripts/` | GDScript gameplay and systems |
| `project.godot` | Godot project configuration |

## Build

Open the project in Godot and use **Project → Export** with the configured export presets. Android export requires the matching Godot export templates and Android build environment.

## Repository

This repository is maintained as a private development and backup repository.

---

*CHAOS DRIVE 3D — Drive fast. Stay sharp. Survive the traffic.*
