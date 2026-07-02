import SwiftUI

struct CurveTracePlotView: View {
    let points: [CurveTracePoint]
    var referencePoints: [CurveTracePoint]? = nil
    var currentRange: CurveCurrentRange = .medium
    var lineColor: Color = .green
    var referenceColor: Color = .secondary.opacity(0.6)

    private var voltagePeak: Double {
        CurveTracerProbe.voltagePeak
    }

    private var currentLimit: Double {
        CurveTracerProbe.currentLimitMilliAmps(for: currentRange)
    }

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 18, dy: 18)
            drawGrid(in: rect, context: &context)
            if let referencePoints, !referencePoints.isEmpty {
                drawTrace(referencePoints, in: rect, context: &context, color: referenceColor, dashed: true)
            }
            drawTrace(points, in: rect, context: &context, color: lineColor, dashed: false)
            drawAxes(in: rect, context: &context)
        }
        .background(Color.black.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .bottomLeading) {
            Text("I (mA)")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(8)
        }
        .overlay(alignment: .bottomTrailing) {
            Text("V")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(8)
        }
        .overlay(alignment: .topTrailing) {
            Text(String(format: "±%.1f Vpk", voltagePeak))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .padding(8)
        }
    }

    private func drawGrid(in rect: CGRect, context: inout GraphicsContext) {
        var grid = Path()
        let columns = 4
        let rows = 4
        for column in 0...columns {
            let x = rect.minX + rect.width * CGFloat(column) / CGFloat(columns)
            grid.move(to: CGPoint(x: x, y: rect.minY))
            grid.addLine(to: CGPoint(x: x, y: rect.maxY))
        }
        for row in 0...rows {
            let y = rect.minY + rect.height * CGFloat(row) / CGFloat(rows)
            grid.move(to: CGPoint(x: rect.minX, y: y))
            grid.addLine(to: CGPoint(x: rect.maxX, y: y))
        }
        context.stroke(grid, with: .color(.white.opacity(0.08)), lineWidth: 1)
    }

    private func drawAxes(in rect: CGRect, context: inout GraphicsContext) {
        var axes = Path()
        axes.move(to: CGPoint(x: rect.midX, y: rect.minY))
        axes.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        axes.move(to: CGPoint(x: rect.minX, y: rect.midY))
        axes.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        context.stroke(axes, with: .color(.white.opacity(0.2)), lineWidth: 1)
    }

    private func drawTrace(
        _ points: [CurveTracePoint],
        in rect: CGRect,
        context: inout GraphicsContext,
        color: Color,
        dashed: Bool
    ) {
        guard points.count > 1 else { return }
        var path = Path()
        for (index, point) in points.enumerated() {
            let location = map(point, into: rect)
            if index == 0 {
                path.move(to: location)
            } else {
                path.addLine(to: location)
            }
        }
        if dashed {
            context.stroke(
                path,
                with: .color(color),
                style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])
            )
        } else {
            context.stroke(path, with: .color(color), lineWidth: 2)
        }
    }

    private func map(_ point: CurveTracePoint, into rect: CGRect) -> CGPoint {
        let x = rect.midX + CGFloat(point.voltage / voltagePeak) * rect.width * 0.42
        let y = rect.midY - CGFloat(point.current / currentLimit) * rect.height * 0.42
        return CGPoint(x: x, y: y)
    }
}
