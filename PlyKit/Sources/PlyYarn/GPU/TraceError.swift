//
//  TraceError.swift
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

/// Why a GPU engine couldn't start, or a pass failed. The CPU engine never throws one.
public enum TraceError: Error, Equatable {
  case noDevice                       // MTLCreateSystemDefaultDevice() gave nil
  case noShaderSource(String)         // that .metal file isn't in Bundle.module
  case compile(String)                // the Metal compiler's message
  case pipeline(String)               // the kernel is missing, or its pipeline won't build
  case noQueue
  case noBuffer
  case commandFailed(String)          // the command buffer ended in .error (a GPU timeout among them)
  case accelerationStructure(String)  // the build failed
}
