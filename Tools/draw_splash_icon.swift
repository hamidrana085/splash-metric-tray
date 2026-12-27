// Draws a fresh app icon for Splash Monitor (from scratch).
// Concept: a clean activity/pulse mark on a rounded tile.
// Usage: swift draw_splash_icon.swift <output.png>
import Cocoa

let args = CommandLine.arguments
guard args.count >= 2 else {
    FileHandle.standardError.write("usage: draw_splash_icon <output.png>\n".data(using: .utf8)!)
    exit(1)
}

let outPath = args[1]
let size: CGFloat = 1024

let image = NSImage(size: NSSize(width: size, height: size))
image.lockFocus()

// Rounded-square tile background.
let bgRect = NSRect(x: 0, y: 0, width: size, height: size)
let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: size * 0.22, yRadius: size * 0.22)
NSGradient(starting: NSColor(red: 0.07, green: 0.08, blue: 0.10, alpha: 1),
           ending: NSColor.black)?.draw(in: bgPath, angle: 90)

// Foreground color: #c7d89c
let ink = NSColor(red: 0.78, green: 0.85, blue: 0.61, alpha: 1.0)

// A clean horizontal pulse/activity line across the middle.
let pulse = NSBezierPath()
pulse.move(to: NSPoint(x: size * 0.20, y: size * 0.50))
pulse.line(to: NSPoint(x: size * 0.38, y: size * 0.50))
pulse.line(to: NSPoint(x: size * 0.46, y: size * 0.66))
pulse.line(to: NSPoint(x: size * 0.54, y: size * 0.34))
pulse.line(to: NSPoint(x: size * 0.62, y: size * 0.50))
pulse.line(to: NSPoint(x: size * 0.80, y: size * 0.50))
pulse.lineWidth = size * 0.075
pulse.lineCapStyle = .round
pulse.lineJoinStyle = .round
ink.setStroke()
pulse.stroke()

image.unlockFocus()

if let tiff = image.tiffRepresentation,
   let rep = NSBitmapImageRep(data: tiff),
   let png = rep.representation(using: .png, properties: [:]) {
    try? png.write(to: URL(fileURLWithPath: outPath))
    print("wrote \(outPath)")
} else {
    exit(2)
}
