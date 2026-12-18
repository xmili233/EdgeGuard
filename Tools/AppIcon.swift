import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

func color(_ rgb: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(rgb >> 16 & 255) / 255, green: CGFloat(rgb >> 8 & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: a)
}

func render(_ size: Int, to url: URL) {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                        space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(size) / 1024
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: scale, y: -scale)
    func fill(_ path: CGPath, _ col: CGColor) {
        ctx.addPath(path); ctx.setFillColor(col); ctx.fillPath()
    }
    func grad(_ path: CGPath, _ colors: [CGColor], _ from: CGPoint, _ to: CGPoint) {
        ctx.saveGState()
        ctx.addPath(path); ctx.clip()
        let gradient = CGGradient(colorsSpace: cs, colors: colors as CFArray, locations: nil)!
        ctx.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation,.drawsAfterEndLocation])
        ctx.restoreGState()
    }
    func stroke(_ path: CGPath, _ col: CGColor, _ w: CGFloat) {
        ctx.setLineWidth(w); ctx.setStrokeColor(col); ctx.addPath(path)
        ctx.setLineCap(.round); ctx.setLineJoin(.round); ctx.strokePath()
    }
    func shadow(_ path: CGPath, dy: CGFloat, radius: CGFloat, opacity: CGFloat) {
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -dy*scale), blur: radius*scale, color: color(0x061338,opacity))
        fill(path, color(0x102B68)); ctx.restoreGState()
    }
    func round(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
        CGPath(roundedRect: CGRect(x:x,y:y,width:w,height:h), cornerWidth:r, cornerHeight:r, transform:nil)
    }
    func p(_ x: CGFloat,_ y: CGFloat) -> CGPoint { CGPoint(x:x,y:y) }
    let base = CGMutablePath()
    base.move(to: p(390,100))
    base.addLine(to:p(634,100))
    base.addCurve(to:p(924,390),control1:p(854,100),control2:p(924,170))
    base.addLine(to:p(924,634))
    base.addCurve(to:p(634,924),control1:p(924,854),control2:p(854,924))
    base.addLine(to:p(390,924))
    base.addCurve(to:p(100,634),control1:p(170,924),control2:p(100,854))
    base.addLine(to:p(100,390))
    base.addCurve(to:p(390,100),control1:p(100,170),control2:p(170,100))
    base.closeSubpath()
    shadow(base,dy:14,radius:22,opacity:0.26)
    grad(base,[color(0x499CFF),color(0x1757D7),color(0x102D99)],p(300,100),p(700,924))
    ctx.saveGState()
    ctx.addPath(base); ctx.clip()
    let shine = CGGradient(colorsSpace:cs,colors:[color(0x6DFAFF,0.58),color(0x31AEFF,0)] as CFArray,locations:nil)!
    ctx.drawRadialGradient(shine,startCenter:p(165,80),startRadius:0,endCenter:p(165,80),endRadius:680,options:[])
    if size >= 64 { stroke(base,color(0xFFFFFF,0.30),10) }
    ctx.restoreGState()

    let body = round(206,255,612,492,100)
    shadow(body,dy:24,radius:32,opacity:0.35)
    grad(body,[color(0xFFFFFF),color(0xC9E2FF)],p(300,255),p(550,750))
    let pane = round(250,300,524,402,60)
    grad(pane,[color(0x2667CE),color(0x08245F)],p(500,300),p(650,705))
    ctx.saveGState()
    ctx.addPath(pane); ctx.clip()
    grad(round(224,280,200,440,0),[color(0x8AFBFF),color(0x28C9F1)],p(330,300),p(330,695))
    fill(round(411,290,34,440,0),color(0xEBF8FF))
    if size >= 64 {
        fill(round(288,357,85,24,12),color(0x125499,0.76))
        fill(round(288,419,64,24,12),color(0x125499,0.65))
    }
    ctx.restoreGState()

    let shield = CGMutablePath()
    shield.move(to:p(666,425))
    shield.addCurve(to:p(700,425),control1:p(676,420),control2:p(690,420))
    shield.addCurve(to:p(847,476),control1:p(761,455),control2:p(802,468))
    shield.addQuadCurve(to:p(869,503),control:p(869,480))
    shield.addLine(to:p(869,585))
    shield.addCurve(to:p(697,820),control1:p(869,690),control2:p(816,766))
    shield.addQuadCurve(to:p(669,820),control:p(683,827))
    shield.addCurve(to:p(497,585),control1:p(550,766),control2:p(497,690))
    shield.addLine(to:p(497,503))
    shield.addQuadCurve(to:p(519,476),control:p(497,480))
    shield.addCurve(to:p(666,425),control1:p(564,468),control2:p(605,455))
    shield.closeSubpath()
    shadow(shield,dy:20,radius:32,opacity:0.48)
    grad(shield,[color(0x89FFE0),color(0x20DCB9),color(0x07A59F)],p(620,415),p(760,810))
    ctx.saveGState()
    ctx.addPath(shield); ctx.clip()
    grad(round(683,410,210,448,0),[color(0x077DAA,0.03),color(0x006B99,0.23)],p(720,430),p(800,818))
    ctx.restoreGState()
    stroke(shield,color(0xECFFFF),size >= 64 ? 24 : 32)
    let check = CGMutablePath()
    check.move(to:p(593,612)); check.addLine(to:p(656,675)); check.addLine(to:p(778,548))
    stroke(check,color(0x006B7E,0.17),60)
    stroke(check,color(0xFFFFFF),size >= 64 ? 50 : 57)
    let out = CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(out,ctx.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(out))
}
let folder = URL(fileURLWithPath:"EdgeGuard.iconset")
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
for length in [16,32,128,256,512] {
    for factor in [1,2] {
        let name = "icon_\(length)x\(length)" + (factor == 2 ? "@2x" : "") + ".png"
        render(length*factor,to:folder.appendingPathComponent(name))
    }
}
