# PlyGround: build, test and run from the terminal, no Xcode window needed.
#   source .env.zsh        (from anywhere; paths resolve from this file)
#
#   core       build the PlyKit package (PlyCore)
#   test       run PlyCore's tests             test --filter GaugeTests
#   app        build the app (Debug)
#   run        build the app, then launch it (quits a running copy first)
#   build      core, then app
#   apptest    the app's unit tests             apptest-ui: the UI tests too
#   xc         open the project in Xcode, when you do want it
#   lsp        point Helix (sourcekit-lsp) at the app: writes buildServer.json, then builds
#   clean      remove PlyKit/.build and build/

PLYGROUND_ROOT=${${(%):-%x}:A:h}
_pg_app_path="$PLYGROUND_ROOT/build/DerivedData/Build/Products/Debug/PlyGround.app"
_pg_xcode=(
  -project "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"
  -scheme PlyGround
  -destination 'platform=macOS,arch=arm64'
  -derivedDataPath "$PLYGROUND_ROOT/build/DerivedData"
)

_pg_core()    { swift build --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_test()    { swift test --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_app()     { xcodebuild "${_pg_xcode[@]}" -configuration Debug build -quiet "$@" && print -P "%F{green}built%f $_pg_app_path" }
_pg_run()     { _pg_app && { pkill -x PlyGround 2>/dev/null; open "$_pg_app_path" } }
_pg_build()   { _pg_core && _pg_app }
_pg_apptest() { xcodebuild "${_pg_xcode[@]}" test -only-testing:PlyGroundTests -quiet "$@" }
_pg_uitest()  { xcodebuild "${_pg_xcode[@]}" test -quiet "$@" }
_pg_lsp()     { ( cd "$PLYGROUND_ROOT" && xcode-build-server config -project PlyGround/PlyGround.xcodeproj -scheme PlyGround --build_root "$PLYGROUND_ROOT/build/DerivedData" >/dev/null ) && { _pg_app; print 'lsp: ready (in Helix, :lsp-restart)' } }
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
alias xc='open "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"'
alias lsp='_pg_lsp'
alias clean='_pg_clean'
