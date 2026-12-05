import SwiftUI

struct SpeechBubble: View {
    let text: String
    let fill: Color
    let ink: Color
    let size: Double
    let position: BubblePosition?
    var tailOffset: CGFloat = 0

    var body: some View {
        let shape = BubbleShape(position: position, tailOffset: tailOffset)
        HStack(spacing: 8) {
            Image(systemName: "bell.fill").font(.system(size: size - 1)).accessibilityHidden(true)
            Text(text).font(.system(size: size, weight: .semibold)).lineLimit(3)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 12).padding(.vertical, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, position == .below ? 7 : 0)
        .padding(.bottom, position == .above ? 7 : 0)
        .padding(.leading, position == .right ? 7 : 0)
        .padding(.trailing, position == .left ? 7 : 0)
        .background(shape.fill(fill))
        .overlay(shape.stroke(Color.primary.opacity(0.16), lineWidth: 1))
        .accessibilityLabel("待办提醒：\(text)")
    }
}

private struct BubbleShape: Shape {
    let position: BubblePosition?
    let tailOffset: CGFloat

    func path(in rect: CGRect) -> Path {
        let depth: CGFloat = 7
        let r = rect.insetBy(dx: 1, dy: 1)
        let l = r.minX + (position == .right ? depth : 0)
        let t = r.minY + (position == .below ? depth : 0)
        let b = r.maxY - (position == .above ? depth : 0)
        let e = r.maxX - (position == .left ? depth : 0)
        guard e > l, b > t else { return Path() }
        let radius = min(12, (e - l) / 4, (b - t) / 4)
        let half = min(6, radius)
        let x = min(max(r.midX + tailOffset, l + radius + half), e - radius - half)
        let y = min(max(r.midY + tailOffset, t + radius + half), b - radius - half)
        var p = Path()
        func line(_ x: CGFloat, _ y: CGFloat) { p.addLine(to: CGPoint(x: x, y: y)) }
        func corner(_ x: CGFloat, _ y: CGFloat, _ cx: CGFloat, _ cy: CGFloat) {
            p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
        }
        p.move(to: CGPoint(x: l + radius, y: t))
        if position == .below { line(x - half, t); line(x, r.minY); line(x + half, t) }
        line(e - radius, t); corner(e, t + radius, e, t)
        if position == .left { line(e, y - half); line(r.maxX, y); line(e, y + half) }
        line(e, b - radius); corner(e - radius, b, e, b)
        if position == .above { line(x + half, b); line(x, r.maxY); line(x - half, b) }
        line(l + radius, b); corner(l, b - radius, l, b)
        if position == .right { line(l, y + half); line(r.minX, y); line(l, y - half) }
        line(l, t + radius); corner(l + radius, t, l, t)
        p.closeSubpath()
        return p
    }
}
