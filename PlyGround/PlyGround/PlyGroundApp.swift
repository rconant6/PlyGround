//
//  PlyGroundApp.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import SwiftUI

@main
struct PlyGroundApp: App {
    var body: some Scene {
        DocumentGroup { document in
            ContentView(document: document)
        } makeDocument: { configuration, context in
            PlyGroundDocument()
        }
    }
}
