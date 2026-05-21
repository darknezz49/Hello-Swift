import SwiftUI

struct StatPieTab: View {
    let items: [GuiWuItem]

    private let colors: [Color] = [
        .blue,
        .green,
        .orange,
        .pink,
        .purple,
        .cyan,
        Color(red: 0.9, green: 0.28, blue: 0.08),
        Color(red: 0.32, green: 0.45, blue: 0.52),
        .brown
    ]

    private var slices: [PieSlice] {
        StatCalculations.getPieData(items)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if slices.isEmpty {
                    Text("还没有可统计的数据")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                } else {
                    PieChartCanvas(slices: slices, colors: colors)
                        .frame(height: 280)
                        .padding(.top, 12)

                    legendList
                }
            }
            .padding(16)
        }
    }

    private var legendList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("价格占比")
                .font(.headline)

            ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                HStack(spacing: 12) {
                    Circle()
                        .fill(colors[index % colors.count])
                        .frame(width: 12, height: 12)

                    Text(slice.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(String(format: "%.1f", slice.percentage))%")
                            .font(.subheadline)
                            .monospacedDigit()
                        Text("¥ \(String(format: "%.2f", slice.price))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                .padding(12)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

private struct PieChartCanvas: View {
    let slices: [PieSlice]
    let colors: [Color]

    private var totalPrice: Double {
        slices.reduce(0) { $0 + $1.price }
    }

    var body: some View {
        Canvas { context, size in
            guard totalPrice > 0 else { return }

            let diameter = min(size.width, size.height)
            let radius = max(0, diameter / 2 - 1)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            var startAngle = Angle(degrees: -90)

            for (index, slice) in slices.enumerated() {
                let sweep = Angle(degrees: slice.price / totalPrice * 360)
                let endAngle = startAngle + sweep
                var path = Path()

                path.move(to: center)
                path.addArc(
                    center: center,
                    radius: radius,
                    startAngle: startAngle,
                    endAngle: endAngle,
                    clockwise: false
                )
                path.closeSubpath()

                context.fill(path, with: .color(colors[index % colors.count]))
                context.stroke(path, with: .color(.white), lineWidth: 1)
                startAngle = endAngle
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
    }
}
