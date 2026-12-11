# Idle Empire

A 3D idle market / tycoon game prototype built with Godot 4.2+.

> Current source snapshot: **2.2.0**. This repository is an actively prepared project, not a claim of production readiness. Contributions, bug reports, and testing feedback are welcome.

## Features in this snapshot

- 3D market environment with shelves, products, checkout equipment, and customer characters.
- Idle business progression, upgrades, experience/levels, quests, and offline earnings (see the game scripts for the implemented rules).
- Procedurally generated product and environment visuals.
- Mobile-oriented viewport and rendering configuration.
- Save data stored locally at `user://idle_empire_save.json`.

## Requirements

- Godot Engine **4.2 or newer**.
- The project is configured for the Godot Compatibility renderer.

## Run locally

1. Download or clone this repository.
2. Open Godot Project Manager.
3. Choose **Import** and select this folder's `project.godot` file.
4. Open the project and press **F6** to run the current main scene, or **F5** to run the project.

No external asset pack is listed as a required dependency in this source snapshot. If you add third-party assets or libraries, document their origin and license here before publishing them.

## Project layout

```text
scenes/                 Main scene
scripts/autoload/       Game configuration, state, and quest systems
scripts/ui/              User interface scripts
scripts/world/           Market world, products, characters, materials, and camera
project.godot            Godot project configuration
icon.svg                 Project icon
```

## Current status and limitations

- This is the **2.2.0 source snapshot**; features and balance may change.
- Android/iOS export has not been verified as part of this release-preparation step. Export templates, SDK/JDK, signing credentials, and platform-specific testing may be required.
- No automated test suite or CI workflow is included yet.
- Please report reproducible issues with your Godot version, operating system, steps to reproduce, and relevant error output. Do not attach passwords, signing keys, or private account data.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Bug reports and focused pull requests are welcome. For substantial changes, open an issue first so the scope can be discussed.

## Security

Please see [SECURITY.md](SECURITY.md) for responsible disclosure guidance.

## License

The original code and project files in this repository are released under the MIT License. See [LICENSE](LICENSE).
