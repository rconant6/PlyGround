//
//  Move.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// One thing she does. A cable is several of these.
public enum Move: Hashable, Sendable {
  case work(Stitch, count: Int = 1, color: Int = 0, from: Held = .left)  // Stitch is its RS name
  case workInOne([Stitch], color: Int = 0)  // several stitches worked into one loop: a bobble's start
  case slip(Int, from: Held, to: Held)  // loops change tools and nothing is made
  case passOver(Int)  // lift n finished loops over the newest one and off
  case wrap(Tool, turns: Int)  // yarn around the loops on a tool
  case put(Tool, Place)  // hold a cable needle in front or in back
  case yarn(Place)  // bring the yarn to the front or back
  case placeMarker(Marker)
  case removeMarker
  case slipMarker
  case turn  // the end of a flat row
  case around  // the end of a round: the next one starts where it began
}
