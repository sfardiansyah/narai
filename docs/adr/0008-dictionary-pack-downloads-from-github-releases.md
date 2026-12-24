# Dictionary Pack downloads from GitHub Releases

**Status**: accepted 2026-12-09

The trimmed full JMdict pack (N5–N1) and its small manifest are published as
assets on GitHub Releases. The app reads the `latest` manifest, compares its
version with the installed `dictionary_meta` row, and downloads only when the
version changes. A `--dart-define=DICTIONARY_MANIFEST_URL=...` build can point
at a CDN or staging manifest without a code change.

**Amended 2026-12-24**: there are two packs. The user chooses N5–N1 or full
JMdict before the first download and can switch in Settings. Each pack has its
own manifest: `dictionary-manifest.json`, unchanged so 0.1.0 installs keep
updating, and `dictionary-full-manifest.json`. Full versions end in `-full`,
which is how the app tells the packs apart. The full pack is gzipped (about
26 MB instead of 65 MB); its manifest adds `unpackedSize`. The choice is a file
beside the pack rather than a Setting, and a backup restore keeps the local
`dictionary_meta` row, because both describe this phone's files.

## Why

- Releases already hold versioned binary assets and are reachable with plain
  HTTPS and HTTP Range, which the downloader relies on for resume.
- The project has no backend or CDN account, and the pack is a build-time
  artifact rather than user data, so a static host is enough.
- The manifest indirection keeps the host replaceable: moving to a CDN later
  changes the `url` in the manifest, not the app.

## Consequences

- Every release must ship both manifests and both packs;
  `tool/build_dictionary.dart` stamps the version into `pack_meta` and writes
  the manifest with the SHA-256 and size.
- The downloader verifies the SHA-256, then opens the pack and compares its
  stamped version with the manifest before installing; the metadata row is
  written only after both checks pass. A mismatch is rejected and retried.
- GitHub serves Range requests, so an interrupted or cancelled download resumes
  from its `.part` file instead of starting over.
- The app binary bundles no dictionary. Manual entry and review work before the
  download finishes; lookups report that the pack is still downloading.
