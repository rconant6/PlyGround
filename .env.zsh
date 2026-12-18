# PlyGround: build, test and run from the terminal, no Xcode window needed.
#   source .env.zsh        (from anywhere; paths resolve from this file)
#
#   core       build the PlyKit package (PlyCore)
#   test       run PlyCore's tests             test --filter GaugeTests
#   app        build the app (Debug)
#   run        build the app, then launch it (quits a running copy first)
#   build      core, then app
#   apptest    the app's unit tests             apptest-ui: the UI tests too
#   yarnbench  time the yarn swatch on each engine, in Release (prints the GPU and its per-pass ms)
#   xc        open the project in Xcode, when you do want it
#   lsp        point Helix (sourcekit-lsp) at the app: writes buildServer.json, then builds
#   clean      remove PlyKit/.build and build/
#   todos      list every TODO: in PlyKit and PlyGround, in color

PLYGROUND_ROOT=${${(%):-%x}:A:h}
_pg_app_path="$PLYGROUND_ROOT/build/DerivedData/Build/Products/Debug/PlyGround.app"
_pg_xcode=(
  -project "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"
  -scheme PlyGround
  -destination 'platform=macOS,arch=arm64'
  -derivedDataPath "$PLYGROUND_ROOT/build/DerivedData"
  # Explicit modules put -explicit-module-build in the build log, and sourcekit-lsp
  # (via xcode-build-server) then fails with "Loading the standard library failed".
  # Every build here writes the log Helix reads, so all of them build implicit.
  SWIFT_ENABLE_EXPLICIT_MODULES=NO
)

_pg_core()    { swift build --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_test()    { swift test --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_app()     { xcodebuild "${_pg_xcode[@]}" -configuration Debug build -quiet "$@" && print -P "%F{green}built%f $_pg_app_path" }
_pg_run()     { _pg_app && { pkill -x PlyGround 2>/dev/null; open "$_pg_app_path" } }
_pg_build()   { _pg_core && _pg_app }
_pg_apptest() { xcodebuild "${_pg_xcode[@]}" test -only-testing:PlyGroundTests -quiet "$@" }
_pg_uitest()  { xcodebuild "${_pg_xcode[@]}" test -quiet "$@" }
# Release, because Debug Swift is several times slower and the CPU's number would mean nothing.
# -enable-testing keeps @testable import working in Release. PLY_BENCH switches the suite on.
_pg_yarnbench() { PLY_BENCH=1 swift test -c release -Xswiftc -enable-testing --package-path "$PLYGROUND_ROOT/PlyKit" --filter SwatchBench "$@" 2>&1 | grep --line-buffered -E 'yarnbench|error|passed after|failed after' }
_pg_lsp()     { ( cd "$PLYGROUND_ROOT" && xcode-build-server config -project PlyGround/PlyGround.xcodeproj -scheme PlyGround --build_root "$PLYGROUND_ROOT/build/DerivedData" >/dev/null ) && { _pg_app; print 'lsp: ready (in Helix, :lsp-restart)' } }
# todos: grep runs from the project root so paths print short; sed does the color
# (macOS grep colors only the match, not file or line). file cyan, line green, TODO: bold yellow.
_pg_todos()   { ( cd "$PLYGROUND_ROOT" && grep -rnE --include='*.swift' --exclude-dir=.build 'TODO:' PlyKit PlyGround ) | sed -E $'s/^([^:]+):([0-9]+):/\e[36m\\1\e[90m:\e[32m\\2\e[90m:\e[0m /; s/TODO:/\e[1;33mTODO:\e[0m/' }
_pg_clean()   { rm -rf "$PLYGROUND_ROOT/PlyKit/.build" "$PLYGROUND_ROOT/build" && print cleaned }

# Aliases, not functions named test/run: an alias only touches what you type,
# so scripts that call the shell's own `test` keep working.
alias core='_pg_core'
alias test='_pg_test'
alias app='_pg_app'
alias run='_pg_run'
alias build='_pg_build'
alias apptest='_pg_apptest'
alias apptest-ui='_pg_uitest'
alias yarnbench='_pg_yarnbench'
alias xc='open "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"'
alias lsp='_pg_lsp'
alias clean='_pg_clean'
alias todos='_pg_todos'
