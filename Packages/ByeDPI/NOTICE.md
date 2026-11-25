# ByeDPI vendor notice

Sources under `Sources/` are adapted from:

- [hufrea/byedpi](https://github.com/hufrea/byedpi) (MIT)
- [mIwr/SwByeDPI](https://github.com/mIwr/SwByeDPI) ByeDPIC / ByeDPIKit wrappers (see upstream LICENSE)

Local `Package.swift` omits SPM `unsafeFlags` so the library can link into an Xcode Network Extension target.
