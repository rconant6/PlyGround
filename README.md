# PlyGround

A knitting design app for the Mac and iPad, written in Swift. Choose a piece, enter your gauge, chart a stitch pattern, and PlyGround works out the sizes and yarn and writes the pattern.

It's a work in progress, and the knitting details are still being checked.

## What it does

- **Sizes from gauge:** scarves, cowls, hats and triangle shawls. Change the yarn or the gauge and the piece is worked out again.
- **Charts:** paint stitches and colors, including cables, bobbles and wraps, or start from the built-in stitch library.
- **Written patterns:** row-by-row instructions that follow the chart, to copy, share or export.
- **Checks:** warnings when a chart row doesn't add up, a size misses, or a color is carried too far.
- **Knitting mode:** keeps your place, row by row.
- **Previews in Metal:** the knitted fabric, the piece on a model, and a close-up of the yarn.

## Building

You need macOS 27 and Xcode 27. The iPad app needs iPadOS 27.

Open `PlyGround/PlyGround.xcodeproj` and run the `PlyGround` scheme. You may need to choose your own signing team first.

Or, from zsh in the terminal:

```sh
source .env.zsh
run     # build and open the Mac app
check   # build everything and run the tests
```

`.env.zsh` lists the other commands. Sourcing it also turns on a Git hook that runs `check` before every push.

## Layout

| Folder | What's in it |
|---|---|
| `PlyKit/Sources/PlyCore` | The knitting: gauge, sizing, charts and pattern writing |
| `PlyKit/Sources/PlyRender` | Draws the fabric and the model with Metal |
| `PlyKit/Sources/PlyYarn` | Renders the yarn close-up |
| `PlyGround` | The SwiftUI app |

## License

Copyright © 2026 Randy Conant.

PlyGround is free software under the [GNU General Public License, version 3](LICENSE). If you share a changed version, you must share its source too. It comes with no warranty.

The PlyGround name and icon aren't included in the license. This is a personal project, so I'm not taking pull requests.

## Credits

Made by Randy Conant, with help from [Claude](https://claude.com/claude-code), Anthropic's AI model, on planning, code, tests and review.
