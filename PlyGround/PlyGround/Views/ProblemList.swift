//
//  ProblemList.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import SwiftUI

/// What's wrong, one line each under a heading: above the pattern, in the Knit tab and under the sizes.
/// Nothing at all when nothing is.
struct ProblemList: View {
  let title: String
  let problems: [String]

  var body: some View {
    if !problems.isEmpty {
      VStack(alignment: .leading, spacing: 4) {
        Label(title, systemImage: "exclamationmark.triangle.fill")
          .font(.callout.bold())
          .foregroundStyle(.red)
        ForEach(problems, id: \.self) { Text($0).font(.callout) }
      }
      .fixedSize(horizontal: false, vertical: true)  // wraps rather than cutting a line off
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(10)
      .background(.red.opacity(0.1), in: .rect(cornerRadius: 8))
      .accessibilityElement(children: .combine)
    }
  }
}
