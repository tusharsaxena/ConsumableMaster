Delta: LibKa0s v1.109.0 -> v1.113.0 (span: v1.109.0 v1.111.0 v1.112.0 v1.113.0)

Written 2026-12-01 by item RV124-CM (Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/`), beside the
v1.124.0 re-vendor bundle. Four tags were carried by earlier runs' re-vendor commits with no bundle of their own. The
newest bundle before this one is `2026-11-20-v1.108.0`, so the span's base is v1.108.0, which is already recorded.
v1.110.0 was never vendored here and is not on the span line.

```sh
grep -vxF -f recorded.txt vendored.txt     # the /dev-copilot:wow-revendor-libka0s 3h listing (horizon 2026-08-25)
# v1.109.0
# v1.111.0
# v1.112.0
# v1.113.0
```

The carrying commits (`git log --format='%h %ad %s' --date=short -S'LibKa0s) <tag>' -- CLAUDE.md | tail -1` per tag):

- **v1.109.0**: `4e39e90` 2026-11-21 FU-RV-CM: Re-vendor LibKa0s v1.109.0 (kit revision 59) and standard v2.117.0;
  `58f292e` re-copied Compat.lua and Sim.lua from the re-cut tag.
- **v1.111.0**: `b49e791` 2026-11-23 SRC-CM-01: Re-vendor LibKa0s v1.111.0 (a strip's right-click opens what its gear
  opens).
- **v1.112.0**: `daa0de3` 2026-11-24 FB-CM-01: Re-vendor LibKa0s v1.112.0 (preview stand-in and FollowColor, disabled
  primary, companion header).
- **v1.113.0**: `c1b0615` 2026-11-24 FB2-CM-01: Re-vendor LibKa0s v1.113.0; `1d2f940` FB2-CM-02 re-vendored the re-cut
  tag (557d7da).
