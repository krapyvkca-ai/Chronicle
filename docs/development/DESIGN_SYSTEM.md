# Design system

`qml/themes/T.qml` is the palette source of truth. Use semantic tokens and verify both themes.

| Token | Dark | Light |
| --- | --- | --- |
| Background | `#101217` | `#eff0f6` |
| Panel | `#1b1e26` | `#ffffff` |
| Graph canvas | `#161920` | `#fafaff` |
| Text | `#e9e5f5` | `#222139` |
| Secondary text | `#92939f` | `#67677c` |
| Accent | `#b4a0f5` | `#6848c2` |
| Addition | `#79c6a1` | `#137956` |
| Deletion | `#e58b98` | `#b73e58` |

Use the launcher’s system font fallback and `LabelText` for UI labels, with monospace for hashes, code and patches. Establish hierarchy through weight, size and spacing. Use the lavender and mint Chronicle mark from [assets/chronicle.svg](../../assets/chronicle.svg) and the existing [SVG icons](../../assets/icons/). Match the rounded panels, fine borders and restrained accent treatments in `Panel`, `ActionButton`, `Field` and `Glyph`.

Without a repository, the Welcome view offers entry to Workspace. The main shell combines Sidebar and Topbar with Workspace, Overview/History, Changes, Branches, Merge Studio, Contributors, Agent Hub and Settings. Time Machine opens from the selected commit. History combines a horizontal graph and a split inspector. Preserve the left-to-right direction and use branch colors for real graph lanes. Keep the layout legible in narrow windows and at different interface scales.

Motion should communicate focus, navigation or a state change. Use the [shared motion tokens](../MOTION.md) for feedback, navigation and graph motion. Respect reduced motion and disabled animation. Avoid continuous effects on idle pages. Preserve keyboard focus, interaction feedback and readable text during transitions.

[Nexus captures](../screenshots/nexus/) and [Foundation screenshots](../screenshots/) show Welcome, Workspace, History, Changes, the split diff, Merge Studio, Time Machine, Contributors and Settings. They were captured with disposable repositories. Generate new screenshots without personal paths or credentials.
