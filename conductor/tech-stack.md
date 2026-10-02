# Technology Stack — Battle Pets

## Engine & Language
- **Engine:** Unity 6.3 LTS (6000.x) — current LTS, built-in 2D skeletal
  animation, official MCP support.
- **Language:** C# (all gameplay code; no visual-scripting dependencies).

## Agent-Driven Development Workflow (OpenCode → Unity)
The primary developer loop is an AI agent (OpenCode) working on this repo.
Tooling chosen to make that first-class:
- **Unity MCP bridge** (`com.unity.ai.assistant` / Unity MCP; community
  fallback: CoplayDev/unity-mcp) — lets the agent create scenes/objects,
  manage assets, run tests, execute C# in-editor, and read the console
  without manual clicks.
- **Unity Test Framework** — edit-mode + play-mode tests, runnable headless
  via CLI so the agent can verify gameplay logic (deterministic battle sim!)
  without opening the Editor UI.
- **Deterministic core rule:** all battle logic must live in plain C# classes
  (no UnityEngine dependencies where possible) so it's unit-testable headlessly.

## Animation & Art Pipeline
- **2D skeletal:** Unity Skeleton2D (built-in, free) for the prototype;
  Spine is a paid upgrade path if Skeleton2D limits emerge.
- **Creature art generation:** local Flux/SDXL via ComfyUI (Windows, local
  GPU); style LoRA for consistency; AI segmentation into layered parts;
  hand-tuned rigs on shared bone templates.
- **Fallback:** if local generation quality disappoints, commission a style
  sheet from a freelance artist and retrain the LoRA.

## Data & Persistence
- **Demo:** local save (JSON/ScriptableObject), no backend.
- **Ghost battles (demo):** AI-filler opponents only; ghost infra deferred.
- **Post-launch ghost infra:** lightweight hosted service (decision deferred
  until after demo).

## Version Control & Build
- **Git + Git LFS** (art assets, rigs, generated textures).
- **CI-ready:** Unity command-line build mode + test runner scripts from day one.

## Explicitly Not Chosen (and why)
- **Godot:** weaker external skeletal/asset ecosystem for this art direction;
  user chose Unity.
- **Spine (upfront):** paid license; Skeleton2D suffices for the vertical slice.
- **PlayFab/Steamworks backend now:** no server needed until ghost battles ship.
