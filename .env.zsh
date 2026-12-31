# PlyGround: build, test and run from the terminal, no Xcode window needed.
#   source .env.zsh        (from anywhere; paths resolve from this file)
#
#   core       build the PlyKit package (PlyCore)
#   test       run PlyCore's tests             test --filter GaugeTests
#   app        build the app (Debug)
#   run        build the app, then launch it (quits a running copy first)
#   build      core, then app
#   apptest    the app's unit tests             apptest-ui: the UI tests too
#   check      core, test, app and apptest, stopping at the first that fails. Every git push runs it
#              first (.githooks/pre-push, turned on by sourcing this file); git push --no-verify skips it.
#   yarnbench  time the yarn swatch on each engine, in Release (prints the GPU and its per-pass ms)
#   xc         open the project in Xcode, when you do want it
#   lsp        point Helix (sourcekit-lsp) at the app: writes buildServer.json, then builds;
#              and adds a second server that checks Swift files as the iPad sees them
#   ipad       build the app for the iPad simulator   ($PLYGROUND_IPAD, default iPad Pro 13-inch (M5))
#   ipadrun    ipad, then boot that simulator, install and launch the app
#   ipadtest   PlyKit's tests on that simulator
#   ipadinstall  build for a real iPad and install it, by cable or Wi-Fi ($PLYGROUND_DEVICE: its
#              name in `xcrun devicectl list devices`, default Randy's iPad). Debug, for testing;
#              Xcode's Run on the iPad does the same with the debugger attached.
#   clean      remove PlyKit/.build and build/
#   todos      list every TODO: in PlyKit and PlyGround, in color
#   docs       back up claude-docs/, CLAUDE.md and design/ to their private repository:
#              docs save "message" commits and pushes; docs log, docs diff … are git's own
#   docsget    on a new clone of PlyGround: fetch those files into place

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

# The iPad simulator: one with iOS 27, the minimum (older iPad models only have older runtimes).
# iPad builds go to build/DerivedData-iOS: Helix's build server reads the Mac build's log in
# build/DerivedData, and an iPad build there would point it at iOS flags.
: ${PLYGROUND_IPAD:="iPad Pro 13-inch (M5)"}
: ${PLYGROUND_DEVICE:="Randy’s iPad"}  # a curly apostrophe, as the iPad names itself
_pg_ipad_app="$PLYGROUND_ROOT/build/DerivedData-iOS/Build/Products/Debug-iphonesimulator/PlyGround.app"
_pg_core()    { swift build --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_test()    { swift test --package-path "$PLYGROUND_ROOT/PlyKit" "$@" }
_pg_app()     { xcodebuild "${_pg_xcode[@]}" -configuration Debug build -quiet "$@" && print -P "%F{green}built%f $_pg_app_path" }
_pg_run()     { _pg_app && { pkill -x PlyGround 2>/dev/null; open "$_pg_app_path" } }
_pg_build()   { _pg_core && _pg_app }
_pg_apptest() { xcodebuild "${_pg_xcode[@]}" test -only-testing:PlyGroundTests -quiet "$@" }
_pg_uitest()  { xcodebuild "${_pg_xcode[@]}" test -quiet "$@" }
_pg_check() {
  local step
  for step in core test app apptest; do
    print -P "%F{cyan}check: $step%f"
    _pg_$step || { print -P "%F{red}check: $step failed%f"; return 1 }
  done
  print -P "%F{green}check: all passed%f"
}
# Git keeps hooks out of a clone until it's told where they are. Only when nothing else is set.
[[ -n "$(git -C "$PLYGROUND_ROOT" config core.hooksPath)" ]] ||
  git -C "$PLYGROUND_ROOT" config core.hooksPath .githooks
# Release, because Debug Swift is several times slower and the CPU's number would mean nothing.
# -enable-testing keeps @testable import working in Release. PLY_BENCH switches the suite on.
_pg_yarnbench() { PLY_BENCH=1 swift test -c release -Xswiftc -enable-testing --package-path "$PLYGROUND_ROOT/PlyKit" --filter SwatchBench "$@" 2>&1 | grep --line-buffered -E 'yarnbench|error|passed after|failed after' }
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
# The docs' repository: its git folder is .docs.git, its files sit in place beside the public repository's.
# -f because .gitignore keeps the same paths out of the public one. docsget refuses to overwrite files.
_pg_docs_url="https://github.com/rconant6/PlyGround-docs.git"
_pg_docsgit() { git --git-dir="$PLYGROUND_ROOT/.docs.git" --work-tree="$PLYGROUND_ROOT" -C "$PLYGROUND_ROOT" "$@" }
_pg_docs() {
  [[ "$1" == save ]] || { _pg_docsgit "$@"; return }
  _pg_docsgit add -A -f -- claude-docs CLAUDE.md design ':(exclude,glob)**/.DS_Store' || return
  _pg_docsgit diff --cached --quiet || _pg_docsgit commit -q -m "${2:-Update the docs}" || return
  _pg_docsgit push -q -u origin main && print 'docs: saved'
}
_pg_docsget() {
  [[ -e "$PLYGROUND_ROOT/.docs.git" ]] && { print 'docs: already here (docs pull)'; return 1 }
  git clone -q --bare "$_pg_docs_url" "$PLYGROUND_ROOT/.docs.git" &&
  _pg_docsgit config core.bare false &&
  _pg_docsgit config status.showUntrackedFiles no &&
  _pg_docsgit config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*' &&
  _pg_docsgit fetch -q && _pg_docsgit branch -q -u origin/main && _pg_docsgit checkout main
}
_pg_ipad()    { xcodebuild -project "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj" -scheme PlyGround \
                  -destination "platform=iOS Simulator,name=$PLYGROUND_IPAD" \
                  -derivedDataPath "$PLYGROUND_ROOT/build/DerivedData-iOS" SWIFT_ENABLE_EXPLICIT_MODULES=NO \
                  -configuration Debug build -quiet "$@" && print -P "%F{green}built%f $_pg_ipad_app" }
# boot fails if it's already booted: that's fine
_pg_ipadrun() { _pg_ipad && { xcrun simctl boot "$PLYGROUND_IPAD" 2>/dev/null; open -a Simulator 2>/dev/null
                  xcrun simctl install "$PLYGROUND_IPAD" "$_pg_ipad_app" &&
                  xcrun simctl launch "$PLYGROUND_IPAD" jp.2815SARrd.PlyGround >/dev/null } }
_pg_ipadtest() { ( cd "$PLYGROUND_ROOT/PlyKit" && xcodebuild -scheme PlyKit-Package \
                  -destination "platform=iOS Simulator,name=$PLYGROUND_IPAD" \
                  -derivedDataPath "$PLYGROUND_ROOT/build/DerivedData-iOS" test -quiet "$@" ) }
# A free (Personal Team) install: xcodebuild registers the iPad and makes a 7-day profile with the
# account signed in to Xcode, then devicectl installs over the cable or the same Wi-Fi.
_pg_ipadinstall() {
  xcodebuild -project "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj" -scheme PlyGround \
    -destination "platform=iOS,name=$PLYGROUND_DEVICE" \
    -derivedDataPath "$PLYGROUND_ROOT/build/DerivedData-iOS" SWIFT_ENABLE_EXPLICIT_MODULES=NO \
    -allowProvisioningUpdates -allowProvisioningDeviceRegistration build -quiet &&
  xcrun devicectl device install app --device "$PLYGROUND_DEVICE" \
    "$PLYGROUND_ROOT/build/DerivedData-iOS/Build/Products/Debug-iphoneos/PlyGround.app"
}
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
alias check='_pg_check'
alias yarnbench='_pg_yarnbench'
alias xc='open "$PLYGROUND_ROOT/PlyGround/PlyGround.xcodeproj"'
alias lsp='_pg_lsp'
alias ipad='_pg_ipad'
alias ipadrun='_pg_ipadrun'
alias ipadtest='_pg_ipadtest'
alias ipadinstall='_pg_ipadinstall'
alias clean='_pg_clean'
alias todos='_pg_todos'
alias docs='_pg_docs'
alias docsget='_pg_docsget'
