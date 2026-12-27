// Draws the Splash logo programmatically based on the reference silhouette.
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

// Black background with rounded corners
let bgRect = NSRect(x: 0, y: 0, width: size, height: size)
let bgPath = NSBezierPath(roundedRect: bgRect, xRadius: size * 0.22, yRadius: size * 0.22)
NSColor.black.setFill()
bgPath.fill()

// Icon color: #c7d89c
let iconColor = NSColor(red: 0.78, green: 0.85, blue: 0.61, alpha: 1.0)
iconColor.setFill()

// Draw the main silhouette shape from the reference
let mainShape = NSBezierPath()

// Starting point - left side of the hand/figure
mainShape.move(to: NSPoint(x: size * 0.32, y: size * 0.38))

// Curve up to form the left finger area
mainShape.curve(to: NSPoint(x: size * 0.38, y: size * 0.52),
                controlPoint1: NSPoint(x: size * 0.30, y: size * 0.44),
                controlPoint2: NSPoint(x: size * 0.34, y: size * 0.48))

// Continue to top center
mainShape.curve(to: NSPoint(x: size * 0.48, y: size * 0.60),
                controlPoint1: NSPoint(x: size * 0.42, y: size * 0.56),
                controlPoint2: NSPoint(x: size * 0.45, y: size * 0.58))

// Right side curve
mainShape.curve(to: NSPoint(x: size * 0.62, y: size * 0.48),
                controlPoint1: NSPoint(x: size * 0.52, y: size * 0.60),
                controlPoint2: NSPoint(x: size * 0.58, y: size * 0.54))

// Bottom right
mainShape.curve(to: NSPoint(x: size * 0.68, y: size * 0.32),
                controlPoint1: NSPoint(x: size * 0.66, y: size * 0.42),
                controlPoint2: NSPoint(x: size * 0.68, y: size * 0.36))

// Bottom curve across
mainShape.curve(to: NSPoint(x: size * 0.50, y: size * 0.24),
                controlPoint1: NSPoint(x: size * 0.64, y: size * 0.26),
                controlPoint2: NSPoint(x: size * 0.56, y: size * 0.22))

// Left bottom curve
mainShape.curve(to: NSPoint(x: size * 0.34, y: size * 0.32),
                controlPoint1: NSPoint(x: size * 0.44, y: size * 0.24),
                controlPoint2: NSPoint(x: size * 0.36, y: size * 0.28))

// Close back to start
mainShape.curve(to: NSPoint(x: size * 0.32, y: size * 0.38),
                controlPoint1: NSPoint(x: size * 0.32, y: size * 0.30),
                controlPoint2: NSPoint(x: size * 0.32, y: size * 0.34))

mainShape.close()

// Fill with the icon color
iconColor.setFill()
mainShape.fill()

// Add the three dots above the main shape
let dotRadius = size * 0.05
let dots: [(CGFloat, CGFloat)] = [
    (0.42, 0.70),  // left dot
    (0.50, 0.76),  // center dot (highest)
    (0.58, 0.70)   // right dot
]

for (dx, dy) in dots {
    let dotRect = NSRect(x: size * dx - dotRadius,
                          y: size * dy - dotRadius,
                          width: dotRadius * 2,
                          height: dotRadius * 2)
    let dotPath = NSBezierPath(ovalIn: dotRect)
    iconColor.setFill()
    dotPath.fill()
}

image.unlockFocus()

// Save as PNG
if let tiffData = image.tiffRepresentation,
   let bitmapRep = NSBitmapImageRep(data: tiffData),
   let pngData = bitmapRep.representation(using: .png, properties: [:]) {
    try? pngData.write(to: URL(fileURLWithPath: outPath))
    print("Created: \(outPath)")
} else {
    exit(2)
}
