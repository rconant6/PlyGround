//
//  Pasteboard.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// The system pasteboard on either platform.
enum Pasteboard {
  /// Replaces what's on the pasteboard with this text.
  static func copy(_ text: String) {
    #if os(macOS)
      // A pasteboard must be cleared before writing, or setString is refused.
      NSPasteboard.general.clearContents()
      NSPasteboard.general.setString(text, forType: .string)
    #else
      UIPasteboard.general.string = text
    #endif
  }
}
