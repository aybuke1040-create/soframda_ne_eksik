# Project release notes

## iOS builds

- Apple accepted version `1.0.59` build `73`, built with the iOS 26.2 SDK, but issued warning `ITMS-90725`.
- Starting in April 2027, every App Store Connect upload/submission must be built with the iOS 27 SDK or later, using Xcode 27 or later.
- Before the next iOS/Codemagic release, verify the selected Codemagic macOS/Xcode build image satisfies this requirement. Do not treat the warning as a source-code defect.
