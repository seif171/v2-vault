# Grasslands Guardian boss (Beam Power)

Voxel Part model built in Studio by `build.luau` then `detail.luau` (both run on `ReplicatedStorage.BeamBoss` at the origin; front = -Z, feet at y=0).
After those, the rig was added in Studio: one core part per bone (WeldConstraints to the rest), Motor6Ds Root, Waist, Neck,
Left/Right Shoulder, Elbow, Hip, Knee, Ankle, each with a `BaseC0` attribute. Glowing cracks were removed at seif's request.

- `BeamBossAnimator.luau` = `ReplicatedStorage.BeamBossAnimator`: code-driven animations (no upload needed) + FX.
  Anims: Idle, Walk, GroundSlam, Hit, Defeated. Only attack is Ground Slam (seif dropped Grass Barrage and Charge).
- `preview.luau` = `Workspace.BossPreview.PreviewCycle` (Script, RunContext Client) cycling the animations.
