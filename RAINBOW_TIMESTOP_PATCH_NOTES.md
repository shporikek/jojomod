# ROTP 1.21.1 — Rainbow Time Stop source patch

Base: ROTP 1.21.1 source archive with The World and the original ability icons.

## Changes in this source iteration

- Time Stop VFX packets now pass the activating player's entity ID and position into the client shader controller.
- The client advances the rainbow phase and supplies `TSTicks` / `TSLength` to the post-process shader each rendered frame. The previous source contained the rainbow-circle GLSL but did not update these phase uniforms from Java.
- The screen-space origin is projected from the activating player into each viewer's viewport. In first person this resolves near the screen centre; for observers it tracks the character's on-screen position. If the source is behind/outside the viewport, it falls back to the screen centre.
- The wave radius is calculated from the farthest viewport corner using aspect-corrected coordinates. It expands to the full viewport and then contracts back to the origin, without a chunk/block radius or distance-based scaling.
- Existing per-skin post-process chains are retained: Star Platinum keeps its gray treatment and The World keeps its original yellowish treatment. No ability icons or textures were edited.

## Verification status

- Archive integrity and source-file comparison were checked.
- Exactly three existing source files were changed: `TimeStopShader.java`, `TimeStopVFXPacket.java`, and `time_stop.fsh`.
- The Gradle build was attempted, but the wrapper could not download Gradle 8.14.3 because `services.gradle.org` could not be resolved in this environment. Therefore this source iteration is **not compiled or verified in-game**, and no working JAR is claimed.
- The visual projection and shader behavior still require an in-game test, especially for third-person viewers and unusual aspect ratios.
