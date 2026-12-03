#!/usr/bin/env swift
//
// make-avatars.swift — draws Melodash's 12 player avatars.
//
// Every character is drawn here with Core Graphics, so the art is ours. The
// app previously used Apple Memoji images, which are Apple's artwork and
// can't ship as an app's own avatars.
//
// Usage (from the repo root):
//   swift scripts/make-avatars.swift Melodash/Assets.xcassets [contact-sheet.png]
//
// Writes avatar-1 … avatar-12 image sets (512×512 PNG, transparent) into the
// asset catalog. The optional second argument also writes a contact sheet of
// all twelve on the app's dark background, for review.
//

import AppKit

let size: CGFloat = 512

// MARK: - Palette

func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha)
}

/// Outline ink: a deep space purple, so outlines read as part of the app's
/// palette rather than plain black.
let ink = rgb(0x221845)
let mouthDark = rgb(0x3A1236)
let tongue = rgb(0xFF6F91)
let blush = rgb(0xFF7AA8, 0.45)
let white = rgb(0xFFFFFF)

/// A body colour as light / base / dark for the soft shading.
struct Tone { let light: CGColor, base: CGColor, dark: CGColor }

func tone(_ light: UInt32, _ base: UInt32, _ dark: UInt32) -> Tone {
    Tone(light: rgb(light), base: rgb(base), dark: rgb(dark))
}

// MARK: - Drawing helpers (top-left origin, y down)

func makeContext() -> CGContext {
    let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: size)
    ctx.scaleBy(x: 1, y: -1)
    ctx.setLineJoin(.round)
    ctx.setLineCap(.round)
    return ctx
}

func ellipse(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x, y: y, width: w, height: h), transform: nil)
}

func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> CGPath {
    ellipse(cx - r, cy - r, 2 * r, 2 * r)
}

func roundedRect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
}

func fill(_ ctx: CGContext, _ path: CGPath, _ color: CGColor) {
    ctx.addPath(path); ctx.setFillColor(color); ctx.fillPath()
}

func stroke(_ ctx: CGContext, _ path: CGPath, _ color: CGColor = ink, width: CGFloat = 10) {
    ctx.addPath(path); ctx.setStrokeColor(color); ctx.setLineWidth(width); ctx.strokePath()
}

/// Fills `path` with a soft 3D shade (light upper-left, dark rim) and outlines it.
func shaded(_ ctx: CGContext, _ path: CGPath, _ t: Tone, outline: Bool = true) {
    let box = path.boundingBox
    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                              colors: [t.light, t.base, t.dark] as CFArray,
                              locations: [0, 0.55, 1])!
    let highlight = CGPoint(x: box.minX + box.width * 0.36, y: box.minY + box.height * 0.3)
    ctx.drawRadialGradient(gradient, startCenter: highlight, startRadius: 0,
                           endCenter: CGPoint(x: box.midX, y: box.midY),
                           endRadius: max(box.width, box.height) * 0.62,
                           options: [.drawsAfterEndLocation])
    ctx.restoreGState()
    if outline { stroke(ctx, path) }
}

/// A big glossy cartoon eye.
func eye(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, look: CGPoint = CGPoint(x: 0, y: 0.15)) {
    let sclera = circle(cx, cy, r)
    fill(ctx, sclera, white)
    stroke(ctx, sclera, width: 8)
    let px = cx + look.x * r * 0.35, py = cy + look.y * r * 0.35
    fill(ctx, circle(px, py, r * 0.56), ink)
    fill(ctx, circle(px - r * 0.2, py - r * 0.22, r * 0.2), white)
    fill(ctx, circle(px + r * 0.18, py + r * 0.2, r * 0.08), white)
}

/// Closed, happy "^" eye.
func happyEye(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx - w / 2, y: cy + w * 0.18))
    p.addQuadCurve(to: CGPoint(x: cx + w / 2, y: cy + w * 0.18), control: CGPoint(x: cx, y: cy - w * 0.45))
    stroke(ctx, p, width: 11)
}

/// Content, closed "‿" eye.
func calmEye(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx - w / 2, y: cy - w * 0.12))
    p.addQuadCurve(to: CGPoint(x: cx + w / 2, y: cy - w * 0.12), control: CGPoint(x: cx, y: cy + w * 0.4))
    stroke(ctx, p, width: 10)
}

/// A wide open smile with a tongue.
func smile(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx - w / 2, y: cy))
    p.addQuadCurve(to: CGPoint(x: cx + w / 2, y: cy), control: CGPoint(x: cx, y: cy + h * 1.9))
    p.addQuadCurve(to: CGPoint(x: cx - w / 2, y: cy), control: CGPoint(x: cx, y: cy + h * 0.25))
    p.closeSubpath()
    fill(ctx, p, mouthDark)
    ctx.saveGState(); ctx.addPath(p); ctx.clip()
    fill(ctx, ellipse(cx - w * 0.3, cy + h * 0.55, w * 0.6, h * 0.9), tongue)
    ctx.restoreGState()
    stroke(ctx, p, width: 8)
}

/// A round "singing" mouth.
func singMouth(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    let p = ellipse(cx - w / 2, cy - h / 2, w, h)
    fill(ctx, p, mouthDark)
    ctx.saveGState(); ctx.addPath(p); ctx.clip()
    fill(ctx, ellipse(cx - w * 0.4, cy + h * 0.1, w * 0.8, h * 0.6), tongue)
    ctx.restoreGState()
    stroke(ctx, p, width: 8)
}

/// A small closed smile line.
func grin(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx - w / 2, y: cy))
    p.addQuadCurve(to: CGPoint(x: cx + w / 2, y: cy), control: CGPoint(x: cx, y: cy + w * 0.5))
    stroke(ctx, p, width: 10)
}

func cheeks(_ ctx: CGContext, _ lx: CGFloat, _ rx: CGFloat, _ y: CGFloat, _ r: CGFloat = 26) {
    fill(ctx, ellipse(lx - r, y - r * 0.6, 2 * r, 1.2 * r), blush)
    fill(ctx, ellipse(rx - r, y - r * 0.6, 2 * r, 1.2 * r), blush)
}

/// A four-point sparkle.
func sparkle(_ ctx: CGContext, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ color: CGColor) {
    let p = CGMutablePath()
    p.move(to: CGPoint(x: cx, y: cy - r))
    p.addQuadCurve(to: CGPoint(x: cx + r, y: cy), control: CGPoint(x: cx, y: cy))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy + r), control: CGPoint(x: cx, y: cy))
    p.addQuadCurve(to: CGPoint(x: cx - r, y: cy), control: CGPoint(x: cx, y: cy))
    p.addQuadCurve(to: CGPoint(x: cx, y: cy - r), control: CGPoint(x: cx, y: cy))
    fill(ctx, p, color)
}

func line(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, width: CGFloat = 10, color: CGColor = ink) {
    let p = CGMutablePath(); p.move(to: a); p.addLine(to: b)
    stroke(ctx, p, color, width: width)
}

// MARK: - The characters

let characters: [(name: String, draw: (CGContext) -> Void)] = [
    ("Green Alien", { c in
        line(c, CGPoint(x: 205, y: 140), CGPoint(x: 160, y: 62))
        line(c, CGPoint(x: 307, y: 140), CGPoint(x: 352, y: 62))
        shaded(c, circle(160, 58, 24), tone(0xFFF6A8, 0xFFD84D, 0xE0A800))
        shaded(c, circle(352, 58, 24), tone(0xFFF6A8, 0xFFD84D, 0xE0A800))
        shaded(c, ellipse(96, 112, 320, 300), tone(0xB8FFB0, 0x4FD86A, 0x1F9A48))
        eye(c, 198, 250, 48); eye(c, 314, 250, 48)
        cheeks(c, 150, 362, 318)
        smile(c, 256, 334, 120, 52)
    }),
    ("Purple Cyclops", { c in
        let horn = { (x: CGFloat, dir: CGFloat) -> CGPath in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: x - 28, y: 150))
            p.addQuadCurve(to: CGPoint(x: x + dir * 30, y: 70), control: CGPoint(x: x - 10, y: 95))
            p.addQuadCurve(to: CGPoint(x: x + 30, y: 150), control: CGPoint(x: x + 22, y: 110))
            p.closeSubpath(); return p
        }
        shaded(c, horn(176, -1), tone(0xFFE3F1, 0xFFB3D6, 0xE07BAE))
        shaded(c, horn(336, 1), tone(0xFFE3F1, 0xFFB3D6, 0xE07BAE))
        shaded(c, ellipse(88, 110, 336, 320), tone(0xDCC2FF, 0x9B6BF2, 0x5E37B8))
        eye(c, 256, 238, 80, look: CGPoint(x: 0.15, y: 0.1))
        cheeks(c, 150, 362, 330)
        singMouth(c, 256, 362, 74, 84)
    }),
    ("Astronaut", { c in
        shaded(c, roundedRect(52, 226, 44, 96, 18), tone(0xFFD0A0, 0xFF9F45, 0xD9701A))
        shaded(c, roundedRect(416, 226, 44, 96, 18), tone(0xFFD0A0, 0xFF9F45, 0xD9701A))
        line(c, CGPoint(x: 360, y: 108), CGPoint(x: 396, y: 52), width: 9)
        shaded(c, circle(398, 48, 16), tone(0xFFB3B3, 0xFF4D6D, 0xC21F45))
        shaded(c, circle(256, 270, 182), tone(0xFFFFFF, 0xE4E8F7, 0x9AA3C8))
        let visor = roundedRect(130, 168, 252, 196, 92)
        shaded(c, visor, tone(0x5B7CFF, 0x2A3C9E, 0x131B52))
        // Visor reflections.
        let shine = CGMutablePath()
        shine.move(to: CGPoint(x: 168, y: 230)); shine.addQuadCurve(to: CGPoint(x: 230, y: 190), control: CGPoint(x: 178, y: 196))
        stroke(c, shine, rgb(0xFFFFFF, 0.75), width: 14)
        fill(c, circle(338, 210, 9), rgb(0xFFFFFF, 0.6))
        // A happy face glowing through the visor.
        happyEye(c, 214, 270, 46); happyEye(c, 298, 270, 46)
        let mouth = CGMutablePath()
        mouth.move(to: CGPoint(x: 226, y: 318)); mouth.addQuadCurve(to: CGPoint(x: 286, y: 318), control: CGPoint(x: 256, y: 350))
        stroke(c, mouth, rgb(0x7FF3FF), width: 9)
    }),
    ("Robot", { c in
        line(c, CGPoint(x: 256, y: 140), CGPoint(x: 256, y: 72))
        shaded(c, circle(256, 64, 22), tone(0xFFB3B3, 0xFF4D6D, 0xC21F45))
        shaded(c, roundedRect(70, 232, 44, 90, 16), tone(0xD9DEEF, 0x9AA3C8, 0x5F6894))
        shaded(c, roundedRect(398, 232, 44, 90, 16), tone(0xD9DEEF, 0x9AA3C8, 0x5F6894))
        shaded(c, roundedRect(100, 140, 312, 280, 64), tone(0xFFFFFF, 0xCFD6EC, 0x8790B8))
        // Face plate and LED eyes.
        fill(c, roundedRect(138, 184, 236, 108, 40), rgb(0x1A2050))
        stroke(c, roundedRect(138, 184, 236, 108, 40), width: 8)
        for x in [204.0, 308.0] {
            fill(c, circle(x, 238, 30), rgb(0x3DD9FF, 0.35))
            fill(c, circle(x, 238, 20), rgb(0x8FF0FF))
            fill(c, circle(x - 6, 232, 6), white)
        }
        // Equalizer mouth.
        fill(c, roundedRect(176, 318, 160, 64, 20), rgb(0x1A2050))
        stroke(c, roundedRect(176, 318, 160, 64, 20), width: 8)
        for (i, h) in [20.0, 38.0, 28.0, 44.0, 24.0].enumerated() {
            let x = 196 + CGFloat(i) * 26
            fill(c, roundedRect(x, 372 - h - 8, 16, h, 6), rgb(0xFF6FD8))
        }
        fill(c, circle(126, 168, 8), rgb(0x5F6894)); fill(c, circle(386, 168, 8), rgb(0x5F6894))
    }),
    ("Three-Eyed Blob", { c in
        shaded(c, ellipse(94, 120, 324, 300), tone(0xFFD6EA, 0xFF7EB9, 0xD93D86))
        fill(c, circle(160, 170, 16), rgb(0xFFFFFF, 0.35)); fill(c, circle(360, 200, 10), rgb(0xFFFFFF, 0.3))
        eye(c, 184, 254, 34); eye(c, 256, 206, 40, look: CGPoint(x: 0, y: -0.1)); eye(c, 328, 254, 34)
        cheeks(c, 150, 362, 320, 22)
        smile(c, 256, 326, 128, 58)
    }),
    ("Space Cat", { c in
        let ear = { (tip: CGPoint, a: CGPoint, b: CGPoint) -> CGPath in
            let p = CGMutablePath(); p.move(to: a); p.addLine(to: tip); p.addLine(to: b); p.closeSubpath(); return p
        }
        shaded(c, ear(CGPoint(x: 140, y: 72), CGPoint(x: 116, y: 236), CGPoint(x: 236, y: 156)), tone(0xFFD9A8, 0xFFA44D, 0xD9731A))
        shaded(c, ear(CGPoint(x: 372, y: 72), CGPoint(x: 396, y: 236), CGPoint(x: 276, y: 156)), tone(0xFFD9A8, 0xFFA44D, 0xD9731A))
        fill(c, ear(CGPoint(x: 150, y: 112), CGPoint(x: 140, y: 200), CGPoint(x: 206, y: 160)), rgb(0xFF9EC0))
        fill(c, ear(CGPoint(x: 362, y: 112), CGPoint(x: 372, y: 200), CGPoint(x: 306, y: 160)), rgb(0xFF9EC0))
        shaded(c, ellipse(96, 140, 320, 276), tone(0xFFE2BF, 0xFFA44D, 0xD9731A))
        // Forehead stripes.
        for dx in [-34.0, 0.0, 34.0] {
            line(c, CGPoint(x: 256 + dx, y: 160), CGPoint(x: 256 + dx * 0.8, y: 196), width: 12, color: rgb(0xD9731A))
        }
        eye(c, 196, 262, 40, look: CGPoint(x: 0.2, y: 0.1)); eye(c, 316, 262, 40, look: CGPoint(x: 0.2, y: 0.1))
        // Nose, mouth, whiskers.
        let nose = CGMutablePath()
        nose.move(to: CGPoint(x: 242, y: 308)); nose.addLine(to: CGPoint(x: 270, y: 308)); nose.addLine(to: CGPoint(x: 256, y: 324)); nose.closeSubpath()
        fill(c, nose, rgb(0xFF6F91)); stroke(c, nose, width: 6)
        let w = CGMutablePath()
        w.move(to: CGPoint(x: 222, y: 336)); w.addQuadCurve(to: CGPoint(x: 256, y: 330), control: CGPoint(x: 238, y: 352))
        w.addQuadCurve(to: CGPoint(x: 290, y: 336), control: CGPoint(x: 274, y: 352))
        stroke(c, w, width: 8)
        for (y, dy) in [(318.0, -10.0), (340.0, 6.0)] {
            line(c, CGPoint(x: 176, y: y), CGPoint(x: 104, y: y + dy), width: 6)
            line(c, CGPoint(x: 336, y: y), CGPoint(x: 408, y: y + dy), width: 6)
        }
        cheeks(c, 168, 344, 306, 20)
    }),
    ("Headphone Alien", { c in
        shaded(c, ellipse(110, 118, 292, 304), tone(0xC4EEFF, 0x45B5F5, 0x1F6FC2))
        // Headband over the head, then ear cups.
        let band = CGMutablePath()
        band.addArc(center: CGPoint(x: 256, y: 290), radius: 178, startAngle: .pi * 1.08, endAngle: .pi * 1.92, clockwise: false)
        stroke(c, band, ink, width: 34)
        stroke(c, band, rgb(0xFF5FC8), width: 18)
        shaded(c, roundedRect(62, 236, 66, 120, 28), tone(0xFFB8EC, 0xFF5FC8, 0xC2288F))
        shaded(c, roundedRect(384, 236, 66, 120, 28), tone(0xFFB8EC, 0xFF5FC8, 0xC2288F))
        happyEye(c, 206, 258, 58); happyEye(c, 306, 258, 58)
        cheeks(c, 176, 336, 306)
        singMouth(c, 256, 344, 66, 72)
        // A floating music note.
        let note = CGMutablePath()
        note.move(to: CGPoint(x: 424, y: 90)); note.addLine(to: CGPoint(x: 424, y: 160))
        stroke(c, note, rgb(0xFFD84D), width: 10)
        line(c, CGPoint(x: 424, y: 90), CGPoint(x: 454, y: 104), width: 10, color: rgb(0xFFD84D))
        fill(c, ellipse(398, 148, 34, 26), rgb(0xFFD84D))
    }),
    ("Star", { c in
        let star = CGMutablePath()
        for i in 0..<10 {
            let r: CGFloat = i % 2 == 0 ? 212 : 104
            let a = -CGFloat.pi / 2 + CGFloat(i) * .pi / 5
            let p = CGPoint(x: 256 + r * cos(a), y: 276 + r * sin(a))
            i == 0 ? star.move(to: p) : star.addLine(to: p)
        }
        star.closeSubpath()
        // A thick round-joined stroke softens the points: ink first for the
        // outline, then the body colour, then the shaded fill on top.
        stroke(c, star, width: 46); stroke(c, star, rgb(0xFFD23F), width: 28)
        shaded(c, star, tone(0xFFF8C4, 0xFFD23F, 0xE69A00), outline: false)
        eye(c, 222, 268, 30); eye(c, 290, 268, 30)
        cheeks(c, 196, 316, 316, 18)
        smile(c, 256, 312, 72, 34)
        sparkle(c, 70, 110, 26, rgb(0xFFFFFF)); sparkle(c, 448, 400, 20, rgb(0x8FF0FF)); sparkle(c, 452, 96, 14, rgb(0xFFB3D6))
    }),
    ("Octopus", { c in
        for (i, x) in [128.0, 186.0, 256.0, 326.0, 384.0].enumerated() {
            let lean: CGFloat = [-26, -10, 0, 10, 26][i]
            let leg = CGMutablePath()
            leg.move(to: CGPoint(x: x - 26, y: 300))
            leg.addQuadCurve(to: CGPoint(x: x + lean - 18, y: 438), control: CGPoint(x: x - 30 + lean, y: 380))
            leg.addQuadCurve(to: CGPoint(x: x + lean + 18, y: 438), control: CGPoint(x: x + lean, y: 462))
            leg.addQuadCurve(to: CGPoint(x: x + 26, y: 300), control: CGPoint(x: x + 30 + lean, y: 380))
            leg.closeSubpath()
            shaded(c, leg, tone(0xB8FFF0, 0x2FD6B8, 0x168F7C))
        }
        shaded(c, ellipse(104, 84, 304, 290), tone(0xC8FFF4, 0x3EE0C2, 0x16A08A))
        for (x, y, r) in [(170.0, 150.0, 20.0), (340.0, 136.0, 14.0), (372.0, 196.0, 10.0)] {
            fill(c, circle(x, y, r), rgb(0xFFFFFF, 0.3))
        }
        eye(c, 206, 236, 42); eye(c, 306, 236, 42)
        cheeks(c, 160, 352, 296, 22)
        grin(c, 256, 302, 64)
    }),
    ("Ringed Planet", { c in
        let ringRect = CGRect(x: 30, y: 226, width: 452, height: 116)
        let ring = CGPath(ellipseIn: ringRect, transform: nil)
        // Back half of the ring, then the planet, then the front half.
        c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: size, height: ringRect.midY))
        stroke(c, ring, ink, width: 40); stroke(c, ring, rgb(0xFFD36E), width: 24)
        c.restoreGState()
        shaded(c, circle(256, 270, 140), tone(0xFFC2A8, 0xFF7A6B, 0xD13F7A))
        for (x, y, w) in [(170.0, 200.0, 70.0), (300.0, 360.0, 90.0)] {
            fill(c, ellipse(x, y, w, 16), rgb(0xFFFFFF, 0.18))
        }
        c.saveGState(); c.clip(to: CGRect(x: 0, y: ringRect.midY, width: size, height: size))
        stroke(c, ring, ink, width: 40); stroke(c, ring, rgb(0xFFD36E), width: 24)
        c.restoreGState()
        // Face sits above the front of the ring, which crosses the planet's middle.
        eye(c, 216, 200, 32); eye(c, 296, 200, 32)
        cheeks(c, 184, 328, 238, 18)
        grin(c, 256, 234, 44)
    }),
    ("Moon", { c in
        shaded(c, circle(256, 262, 160), tone(0xFFFFF0, 0xEFE8C2, 0xB8AE80))
        for (x, y, r) in [(176.0, 196.0, 26.0), (348.0, 318.0, 34.0), (316.0, 168.0, 16.0), (190.0, 348.0, 14.0)] {
            fill(c, circle(x, y, r), rgb(0xC9BF8F, 0.7))
            stroke(c, circle(x, y, r), rgb(0xA89E70), width: 4)
        }
        calmEye(c, 216, 262, 52); calmEye(c, 300, 262, 52)
        cheeks(c, 186, 330, 302, 22)
        grin(c, 258, 312, 56)
        sparkle(c, 82, 96, 30, rgb(0xFFF6A8)); sparkle(c, 440, 120, 18, rgb(0xFFFFFF)); sparkle(c, 432, 446, 22, rgb(0xB8A8FF))
    }),
    ("UFO Pilot", { c in
        // Glass dome with the pilot inside.
        let dome = ellipse(140, 100, 232, 250)
        fill(c, dome, rgb(0x8FF0FF, 0.25))
        shaded(c, ellipse(196, 170, 120, 112), tone(0xB8FFB0, 0x4FD86A, 0x1F9A48))
        line(c, CGPoint(x: 236, y: 176), CGPoint(x: 222, y: 140), width: 7)
        line(c, CGPoint(x: 276, y: 176), CGPoint(x: 290, y: 140), width: 7)
        fill(c, circle(222, 138, 9), rgb(0xFFD84D)); fill(c, circle(290, 138, 9), rgb(0xFFD84D))
        eye(c, 236, 220, 20); eye(c, 278, 220, 20)
        grin(c, 257, 254, 26)
        let glare = CGMutablePath()
        glare.move(to: CGPoint(x: 176, y: 210)); glare.addQuadCurve(to: CGPoint(x: 226, y: 132), control: CGPoint(x: 178, y: 150))
        stroke(c, glare, rgb(0xFFFFFF, 0.7), width: 12)
        stroke(c, dome, width: 10)
        // Saucer.
        let saucer = ellipse(48, 282, 416, 128)
        shaded(c, saucer, tone(0xF0F2FF, 0xB4BBE0, 0x6E77A8))
        fill(c, ellipse(110, 300, 292, 40), rgb(0x6E77A8, 0.45))
        for (i, x) in [118.0, 186.0, 256.0, 326.0, 394.0].enumerated() {
            let colors: [UInt32] = [0xFF5FC8, 0xFFD84D, 0x8FF0FF, 0xFFD84D, 0xFF5FC8]
            fill(c, circle(x, 362 + (i == 0 || i == 4 ? -6 : 0), 15), rgb(colors[i]))
            stroke(c, circle(x, 362 + (i == 0 || i == 4 ? -6 : 0), 15), width: 6)
        }
    }),
]

// MARK: - Output

func png(_ ctx: CGContext) -> Data {
    let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    return rep.representation(using: .png, properties: [:])!
}

let arguments = CommandLine.arguments
guard arguments.count >= 2 else {
    print("usage: make-avatars <Assets.xcassets> [contact-sheet.png]")
    exit(64)
}
let catalog = URL(fileURLWithPath: arguments[1])
var images: [CGImage] = []

for (index, character) in characters.enumerated() {
    let ctx = makeContext()
    character.draw(ctx)
    images.append(ctx.makeImage()!)
    let name = "avatar-\(index + 1)"
    let set = catalog.appendingPathComponent("\(name).imageset")
    try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
    try png(ctx).write(to: set.appendingPathComponent("\(name).png"))
    let contents = """
    {
      "images" : [
        {
          "filename" : "\(name).png",
          "idiom" : "universal"
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }

    """
    try contents.write(to: set.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    print("\(name): \(character.name)")
}

if arguments.count >= 3 {
    // 6 × 2 grid on the app's dark navy, like the avatar picker.
    let cell: CGFloat = 256, gap: CGFloat = 24
    let w = Int(6 * cell + 7 * gap), h = Int(2 * cell + 3 * gap)
    let sheet = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    sheet.setFillColor(rgb(0x0A0E2A)); sheet.fill(CGRect(x: 0, y: 0, width: w, height: h))
    for (i, image) in images.enumerated() {
        let col = CGFloat(i % 6), row = CGFloat(1 - i / 6)
        let rect = CGRect(x: gap + col * (cell + gap), y: gap + row * (cell + gap), width: cell, height: cell)
        sheet.setFillColor(rgb(0xFFFFFF, 0.05))
        sheet.addPath(CGPath(roundedRect: rect, cornerWidth: 28, cornerHeight: 28, transform: nil)); sheet.fillPath()
        sheet.draw(image, in: rect.insetBy(dx: 18, dy: 18))
    }
    let rep = NSBitmapImageRep(cgImage: sheet.makeImage()!)
    try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arguments[2]))
}
