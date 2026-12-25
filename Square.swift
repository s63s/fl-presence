import AppKit
let source = NSImage(contentsOfFile:CommandLine.arguments[1])!
let target = NSImage(size:NSSize(width:512,height:512))
target.lockFocus()
let width = 512 * source.size.width / source.size.height
source.draw(in:NSRect(x:(512-width)/2,y:0,width:width,height:512))
target.unlockFocus()
let bitmap = NSBitmapImageRep(data:target.tiffRepresentation!)!
try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:CommandLine.arguments[2]))
