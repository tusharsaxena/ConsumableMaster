# Candidates: LibKa0s v1.141.0 -> v1.142.0

**Class A (delivered on the copy):** nothing visible. The four moved majors are unconsumed, so the new
code loads but draws nothing for this addon.

**Class B (host change required):** none. Every new surface sits under a major this addon does not look
up.

**Class C (whole-module adoption), each with its new v1.142.0 settings:**

- `LibKa0s-Callout-1.0` minor 9 / CalloutSettings 8: `alpha`, `tagScale`, `fade` (CHANGELOG v1.142.0,
  *The call-out's opacity, tag line size and fade-out duration*).
- `LibKa0s-WaypointArrow-1.0` minor 6 / WaypointArrowSettings 4: `alpha` (`docs/api/WaypointArrow/version-6.4.1-docs.md`).
- `LibKa0s-Toast-1.0` minor 6: `d.alpha`, `d.channel`, `SetAlpha` (`docs/api/Toast/version-6-docs.md`).
- `LibKa0s-Feed-1.0` minor 6 (FeedModel 10, FeedInput 4): `layout.alpha`
  (`docs/api/Feed/version-6.10.9.3.4.4-docs.md`).

ConsumableMaster shows no call-out, waypoint, toast or feed today. Whether any of them earns a place is a
design question, not a re-vendor one. Recommendation: **deferred to the addon's next settings coverage
pass** (`/dev-copilot:wow-settings-coverage`), per this run's brief. Blast radius if ever adopted:
additive (a new module and its settings rows; nothing the addon owns is replaced).
