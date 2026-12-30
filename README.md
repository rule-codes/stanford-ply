# stanford-ply

An independent implementation of Stanford PLY. Not affiliated with, endorsed by or certified by Stanford University.

PLY, the polygon file format whose header describes its own elements, read and written.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/stanford-ply", branch: "main")`
- `.product(name: "Stanford PLY", package: "stanford-ply")`
- `.product(name: "Stanford PLY Mesh", package: "stanford-ply")`, which needs `traits: ["Mesh"]` on the `.package` line

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Stanford PLY` (library)
- `Stanford PLY Mesh` (library)

## Traits

- `Mesh`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Stanford_PLY

- `Stanford.PLY` (struct)
- `Stanford.PLY.Element` (struct)
- `Stanford.PLY.Encoding` (enum)
- `Stanford.PLY.Error` (enum)
- `Stanford.PLY.Line` (struct)
- `Stanford.PLY.Lists` (struct)
- `Stanford.PLY.Name` (struct)
- `Stanford.PLY.Property` (struct)
- `Stanford.PLY.Property.Column` (enum)
- `Stanford.PLY.Scalar` (enum)
- `Stanford.PLY.Values` (enum)
