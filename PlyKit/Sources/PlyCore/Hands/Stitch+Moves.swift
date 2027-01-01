//
//  Stitch+Moves.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

extension Stitch {
  var isOneMove: Bool {
    switch self {
    case .cable(_), .bobble(_), .wrap(_), .slip, .noStitch: false
    case .knit, .purl, .yo, .k2tog, .ssk, .ktbl, .p2tog,
      .ssp, .k3tog, .sssk, .sk2p, .cdd, .m1L, .m1R, .kfb:
      true
    }
  }
  var isPurled: Bool {
    switch self {
    case .purl, .p2tog, .ssp: true
    case .k2tog, .k3tog, .ssk, .sssk, .sk2p, .knit, .yo, .noStitch,
      .ktbl, .slip, .cdd, .m1L, .m1R, .kfb, .cable, .bobble, .wrap:
      false
    }
  }
}
