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
#   lsp        point Helix (sourcekit-lsp) at the app: writes buildServer.json, then builds;
#              and adds a second server that checks Swift files as the iPad sees them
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
# A second sourcekit-lsp in Helix compiles every Swift file for the iPad simulator, so code under
# #if os(iOS) gets checked too; it reports diagnostics only (the Mac one does completion and the
# rest), so an error in shared code shows twice. It finds the iPad SDK through a Swift SDK bundle,
# the one way SwiftPM inside sourcekit-lsp takes a sysroot (flags lose to the Mac's -isysroot).
# Both files hold this machine's paths: build/ and .helix/ are git-ignored.
_pg_lsp_ipad() {
  local sdk bundle=$PLYGROUND_ROOT/build/swift-sdks/ipad-sim.artifactbundle
  sdk=$(xcrun --sdk iphonesimulator --show-sdk-path) || return
  mkdir -p "$bundle/ipad-sim" "$PLYGROUND_ROOT/.helix"
  print '{"schemaVersion": "1.0", "artifacts": {"ipad-sim": {"type": "swiftSDK", "version": "1.0",
  "variants": [{"path": "ipad-sim", "supportedTriples": ["arm64-apple-macosx"]}]}}}' >| "$bundle/info.json"
  print "{\"schemaVersion\": \"4.0\", \"targetTriples\": {\"arm64-apple-ios27.0-simulator\": {\"sdkRootPath\": \"$sdk\"}}}" >| "$bundle/ipad-sim/swift-sdk.json"
  print -r -- "# Written by \`lsp\` (.env.zsh). Two servers on every Swift file: the Mac's does everything,
# the iPad's (the simulator SDK) only reports diagnostics, so #if os(iOS) code is checked too.
[[language]]
name = \"swift\"
language-servers = [\"sourcekit-lsp\", { name = \"sourcekit-ipad\", only-features = [\"diagnostics\"] }]

[language-server.sourcekit-ipad]
command = \"sourcekit-lsp\"
config = { swiftPM = { swiftSDKsDirectory = \"$PLYGROUND_ROOT/build/swift-sdks\", swiftSDK = \"ipad-sim\", scratchPath = \"$PLYGROUND_ROOT/build/lsp-ipad\" } }" >| "$PLYGROUND_ROOT/.helix/languages.toml"
}
_pg_lsp()     { _pg_lsp_ipad && ( cd "$PLYGROUND_ROOT" && xcode-build-server config -project PlyGround/PlyGround.xcodeproj -scheme PlyGround --build_root "$PLYGROUND_ROOT/build/DerivedData" >/dev/null ) && { _pg_app; print 'lsp: ready (in Helix, :lsp-restart)' } }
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
alias xc='open "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"'
alias lsp='_pg_lsp'
alias clean='_pg_clean'
alias todos='_pg_todos'
