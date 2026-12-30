import AppKit
let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:1024,pixelsHigh:1024,bitsPerSample:8,samplesPerPixel:3,hasAlpha:false,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
NSGradient(starting:NSColor(red:0.035,green:0.055,blue:0.15,alpha:1),ending:NSColor(red:0.18,green:0.15,blue:0.43,alpha:1))!.draw(in:NSRect(x:0,y:0,width:1024,height:1024),angle:55)
for (x,y) in [(204,204),(204,534),(534,204),(594,594)] {
    (x == 594 ? NSColor.white : NSColor(red:0.28,green:0.97,blue:0.80,alpha:1)).setFill()
    NSBezierPath(roundedRect:NSRect(x:x,y:y,width:265,height:265),xRadius:65,yRadius:65).fill()
}
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"App/Assets.xcassets/AppIcon.appiconset/Icon.png"))
