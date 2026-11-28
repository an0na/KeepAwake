// KeepAwake App 图标 v6 — 以 Caffeinated 为原型
// 构成: 鲜蓝渐变 squircle + 深色内描边 + 白色渐变咖啡杯(杯口椭圆/杯把圆环/深色液面)
import AppKit
import CoreGraphics

let size: CGFloat = CGFloat(CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2])! : 1024)
let s = size / 1024.0

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                    bytesPerRow: 0, space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

// ---------- 1. Squircle 底板 + 8.5% 边距 ----------
let margin = size * 0.085
let rect = CGRect(x: margin, y: margin, width: size - margin*2, height: size - margin*2)
let radius = (size - margin*2) * 0.225
ctx.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
ctx.clip()

// 鲜蓝渐变 (原型: 亮天蓝 -> 深钴蓝)
let bg = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 0.23, green: 0.70, blue: 0.94, alpha: 1),   // 顶部亮天蓝
    CGColor(red: 0.09, green: 0.42, blue: 0.87, alpha: 1),   // 底部钴蓝
] as CFArray, locations: [0, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 0, y: size), end: CGPoint(x: 0, y: 0), options: [])

let cx = size/2

// ---------- 2b. 杯身 (白色渐变, 上宽下圆的碗形) ----------

// 杯口椭圆中心 y=610s, 杯底 y=330s
let rimCy: CGFloat = 610 * s
let rimRx: CGFloat = 215 * s
let rimRy: CGFloat = 52 * s
let bowlBottomY: CGFloat = 330 * s

// 杯身路径: 沿杯口左右边缘向下, 底部大圆角收拢
let bodyGrad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.00, green: 1.00, blue: 1.00, alpha: 1),
    CGColor(red: 0.80, green: 0.88, blue: 0.98, alpha: 1),
] as CFArray, locations: [0, 1])!
// 先造路径再 clip 渐变
let body = CGMutablePath()
body.move(to: CGPoint(x: cx - rimRx, y: rimCy))
body.addLine(to: CGPoint(x: cx - rimRx + 14*s, y: bowlBottomY + 130*s))
body.addCurve(to: CGPoint(x: cx, y: bowlBottomY),
              control1: CGPoint(x: cx - rimRx + 30*s, y: bowlBottomY + 45*s),
              control2: CGPoint(x: cx - 120*s, y: bowlBottomY))
body.addCurve(to: CGPoint(x: cx + rimRx - 14*s, y: bowlBottomY + 130*s),
              control1: CGPoint(x: cx + 120*s, y: bowlBottomY),
              control2: CGPoint(x: cx + rimRx - 30*s, y: bowlBottomY + 45*s))
body.addLine(to: CGPoint(x: cx + rimRx, y: rimCy))
body.addQuadCurve(to: CGPoint(x: cx - rimRx, y: rimCy), control: CGPoint(x: cx, y: rimCy + rimRy*1.6))
body.closeSubpath()
ctx.addPath(body)
ctx.clip()
ctx.drawLinearGradient(bodyGrad, start: CGPoint(x: 0, y: rimCy), end: CGPoint(x: 0, y: bowlBottomY), options: [])
ctx.resetClip()

// ---------- 3. 杯口: 外白椭圆 + 内深蓝液面 ----------
// 外圈 (杯沿厚度)
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
ctx.fillEllipse(in: CGRect(x: cx - rimRx, y: rimCy - rimRy, width: rimRx*2, height: rimRy*2))
// 液面 (深蓝, 内缩 20s)
ctx.setFillColor(CGColor(red: 0.04, green: 0.35, blue: 0.72, alpha: 1))
ctx.fillEllipse(in: CGRect(x: cx - rimRx + 20*s, y: rimCy - rimRy + 14*s,
                           width: (rimRx - 20*s)*2, height: (rimRy - 14*s)*2))

// ---------- 4. 杯把: 最后画, 右侧圆环, 端点叠在白杯上自然衔接 ----------
let handleC = CGPoint(x: cx + rimRx + 30*s, y: rimCy - 130*s)
ctx.setStrokeColor(CGColor(red: 0.93, green: 0.96, blue: 1.00, alpha: 1))
ctx.setLineWidth(52 * s)
ctx.addArc(center: handleC, radius: 95 * s,
           startAngle: -.pi * 0.62, endAngle: .pi * 0.62, clockwise: false)
ctx.strokePath()

// ---------- 输出 ----------
let img = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: img)
let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("OK \(size)x\(size)")
