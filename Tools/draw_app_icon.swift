// Renders the Splash Monitor app icon to a PNG.
// Usage: swift draw_app_icon.swift <output.png> [size]
import Cocoa

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write("usage: draw_app_icon <output.png> [size]\n".data(using: .utf8)!)
    exit(1)
}
let outPath = args[1]
let size = args.count >= 3 ? CGFloat(Double(args[2]) ?? 1024) : 1024

let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

let rect = NSRect(x: 0, y: 0, width: size, height: size)
let corner = size * 0.22

// Background: rounded square with a subtle vertical gradient.
let bg = NSBezierPath(roundedRect: rect, xRadius: corner, yRadius: corner)
NSGradient(starting: NSColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1),
           ending: NSColor(red: 0.03, green: 0.04, blue: 0.07, alpha: 1))?.draw(in: bg, angle: 90)

// Motif: a single bold pulse spike — the universal symbol for live
// metrics. One tall peak with two side segments, centered.
let pulse = NSBezierPath()
let cx = size * 0.5
pulse.move(to: NSPoint(x: size * 0.18, y: size * 0.5))
pulse.line(to: NSPoint(x: size * 0.38, y: size * 0.5))
pulse.line(to: NSPoint(x: size * 0.46, y: size * 0.62))
pulse.line(to: NSPoint(x: cx, y: size * 0.30))
pulse.line(to: NSPoint(x: size * 0.56, y: size * 0.66))
pulse.line(to: NSPoint(x: size * 0.64, y: size * 0.46))
pulse.line(to: NSPoint(x: size * 0.82, y: size * 0.5))
pulse.lineWidth = size * 0.055
pulse.lineCapStyle = .round
pulse.lineJoinStyle = .round
NSColor(red: 0.30, green: 0.82, blue: 0.92, alpha: 1).setStroke()
pulse.stroke()

image.unlockFocus()

// Write PNG to disk.
if let tiff = image.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try? png.write(to: URL(fileURLWithPath: outPath))
    print("wrote \(outPath)")
} else {
    exit(2)
}
