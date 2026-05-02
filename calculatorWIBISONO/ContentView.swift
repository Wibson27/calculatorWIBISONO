import SwiftUI

// MARK: - Calculator Engine

struct HistoryEntry: Identifiable {
    let id = UUID()
    let expression: String
    let result: String
}

class CalculatorEngine: ObservableObject {
    @Published var displayText = "0"
    @Published var expressionText = ""
    @Published var history: [HistoryEntry] = []

    private var input = "0"
    private var firstOperand: Double?
    private var pendingOp: String?
    private var isNewInput = true

    var acLabel: String {
        input == "0" && firstOperand == nil ? "AC" : "C"
    }

    func tap(_ key: String) {
        switch key {
        case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9":
            handleDigit(key)
        case ".":
            handleDecimal()
        case "+", "−", "×", "÷":
            handleOperation(key)
        case "=":
            handleEquals()
        case "AC", "C":
            handleClear()
        case "+/-":
            handleToggleSign()
        case "%":
            handlePercent()
        case "⌫":
            handleBackspace()
        default:
            break
        }
    }

    private func handleDigit(_ d: String) {
        if isNewInput {
            input = d == "0" ? "0" : d
            isNewInput = false
        } else if input == "0" {
            input = d
        } else {
            if input.filter({ $0.isNumber }).count < 9 {
                input += d
            }
        }
        refreshDisplay()
    }

    private func handleDecimal() {
        if isNewInput {
            input = "0."
            isNewInput = false
        } else if !input.contains(".") {
            input += "."
        }
        refreshDisplay()
    }

    private func handleOperation(_ op: String) {
        let val = Double(input) ?? 0
        if let first = firstOperand, let pending = pendingOp, !isNewInput {
            let result = compute(first, pending, val)
            firstOperand = result
            input = exprFormat(result)
            expressionText = "\(exprFormat(result)) \(op)"
        } else {
            firstOperand = val
            expressionText = "\(exprFormat(val)) \(op)"
        }
        pendingOp = op
        isNewInput = true
        refreshDisplay()
    }

    private func handleEquals() {
        guard let first = firstOperand, let op = pendingOp else { return }
        let second = Double(input) ?? 0
        let result = compute(first, op, second)
        let expr = "\(exprFormat(first)) \(op) \(exprFormat(second)) ="
        let resultStr = displayFormat(result)
        history.append(HistoryEntry(expression: expr, result: resultStr))
        if history.count > 30 { history.removeFirst() }
        expressionText = expr
        firstOperand = result
        input = exprFormat(result)
        pendingOp = nil
        isNewInput = true
        refreshDisplay()
    }

    private func handleClear() {
        if input != "0" {
            input = "0"
        } else {
            firstOperand = nil
            pendingOp = nil
            expressionText = ""
        }
        isNewInput = true
        refreshDisplay()
    }

    private func handleToggleSign() {
        if input.hasPrefix("-") { input.removeFirst() }
        else if input != "0" { input = "-" + input }
        refreshDisplay()
    }

    private func handlePercent() {
        guard let val = Double(input) else { return }
        let result = firstOperand != nil ? firstOperand! * val / 100.0 : val / 100.0
        input = exprFormat(result)
        refreshDisplay()
    }

    private func handleBackspace() {
        guard !isNewInput else { return }
        if input.count <= 1 || (input.count == 2 && input.hasPrefix("-")) {
            input = "0"
        } else {
            input.removeLast()
            if input == "-" { input = "0" }
        }
        refreshDisplay()
    }

    private func compute(_ a: Double, _ op: String, _ b: Double) -> Double {
        switch op {
        case "+": return a + b
        case "−": return a - b
        case "×": return a * b
        case "÷": return b == 0 ? .nan : a / b
        default:  return b
        }
    }

    func exprFormat(_ v: Double) -> String {
        if v.isNaN { return "Error" }
        if v.isInfinite { return v > 0 ? "∞" : "-∞" }
        let absV = abs(v)
        if absV >= 1e10 || (absV < 1e-6 && absV > 0) { return String(format: "%.3e", v) }
        if v.truncatingRemainder(dividingBy: 1) == 0 { return "\(Int(v))" }
        var s = String(format: "%.9f", v)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    private func displayFormat(_ v: Double) -> String {
        if v.isNaN { return "Error" }
        if v.isInfinite { return v > 0 ? "∞" : "-∞" }
        let absV = abs(v)
        if absV >= 1e10 || (absV < 1e-6 && absV > 0) { return String(format: "%.3e", v) }
        if v.truncatingRemainder(dividingBy: 1) == 0 {
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.usesGroupingSeparator = true
            return f.string(from: NSNumber(value: v)) ?? "\(Int(v))"
        }
        var s = String(format: "%.9f", v)
        while s.hasSuffix("0") { s.removeLast() }
        if s.hasSuffix(".") { s.removeLast() }
        return s
    }

    private func refreshDisplay() {
        if input.hasSuffix(".") { displayText = input; return }
        if let val = Double(input) { displayText = displayFormat(val) }
        else { displayText = input }
    }
}

// MARK: - Theme

enum AppTheme: String, CaseIterable, Identifiable {
    case classic, violet, midnight, sunset, forest

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }

    var background: Color {
        switch self {
        case .classic:  return Color(r: 28,  g: 28,  b: 30)
        case .violet:   return Color(r: 14,  g: 0,   b: 32)
        case .midnight: return Color(r: 8,   g: 16,  b: 36)
        case .sunset:   return Color(r: 18,  g: 6,   b: 0)
        case .forest:   return Color(r: 5,   g: 20,  b: 5)
        }
    }

    var digitBg: Color {
        switch self {
        case .classic:  return Color(r: 51,  g: 51,  b: 51)
        case .violet:   return Color(r: 36,  g: 12,  b: 62)
        case .midnight: return Color(r: 16,  g: 32,  b: 58)
        case .sunset:   return Color(r: 52,  g: 16,  b: 4)
        case .forest:   return Color(r: 12,  g: 36,  b: 12)
        }
    }

    var functionBg: Color {
        switch self {
        case .classic:  return Color(r: 165, g: 165, b: 165)
        case .violet:   return Color(r: 95,  g: 45,  b: 135)
        case .midnight: return Color(r: 35,  g: 70,  b: 110)
        case .sunset:   return Color(r: 115, g: 45,  b: 0)
        case .forest:   return Color(r: 35,  g: 85,  b: 35)
        }
    }

    var operatorBg: Color {
        switch self {
        case .classic:  return Color(r: 255, g: 159, b: 10)
        case .violet:   return Color(r: 195, g: 55,  b: 180)
        case .midnight: return Color(r: 0,   g: 165, b: 210)
        case .sunset:   return Color(r: 255, g: 98,  b: 30)
        case .forest:   return Color(r: 68,  g: 170, b: 68)
        }
    }

    var digitFg: Color    { .white }
    var functionFg: Color { self == .classic ? .black : .white }
    var operatorFg: Color { .white }
    var displayFg: Color  { .white }
}

extension Color {
    init(r: Int, g: Int, b: Int) {
        self.init(red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255)
    }
}

// MARK: - Button Shape

enum ButtonShape: String, CaseIterable, Identifiable {
    case circle, squircle, star
    var id: String { rawValue }
    var iconName: String {
        switch self {
        case .circle:   return "circle.fill"
        case .squircle: return "square.fill"
        case .star:     return "star.fill"
        }
    }
}

// Type-erased Shape for iOS 16 compatibility
struct AnyShape: Shape {
    private let builder: (CGRect) -> Path
    init<S: Shape>(_ s: S) { builder = { s.path(in: $0) } }
    func path(in rect: CGRect) -> Path { builder(rect) }
}

struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let cx = rect.midX, cy = rect.midY
        let outer = min(rect.width, rect.height) / 2.0
        let inner = outer * 0.42
        var path = Path()
        for i in 0..<10 {
            let r: CGFloat = i.isMultiple(of: 2) ? outer : inner
            let theta = (Double(i) * .pi / 5.0) - (.pi / 2.0)
            let pt = CGPoint(x: cx + r * CGFloat(cos(theta)),
                             y: cy + r * CGFloat(sin(theta)))
            i == 0 ? path.move(to: pt) : path.addLine(to: pt)
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Calc Button View

struct CalcButtonView: View {
    let label: String
    let bg: Color
    let fg: Color
    let size: CGFloat
    let shape: ButtonShape
    let isWide: Bool
    let action: () -> Void

    @GestureState private var pressed = false

    private var width: CGFloat { isWide ? size * 2 + 12 : size }

    private var clipShape: AnyShape {
        if isWide {
            return shape == .circle
                ? AnyShape(Capsule())
                : AnyShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
        }
        switch shape {
        case .circle:   return AnyShape(Circle())
        case .squircle: return AnyShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
        case .star:     return AnyShape(StarShape())
        }
    }

    var body: some View {
        Group {
            if label == "⌫" {
                Image(systemName: "delete.backward.fill")
                    .font(.system(size: size * 0.32, weight: .medium))
            } else {
                Text(label)
                    .font(labelFont)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            }
        }
        .foregroundColor(fg)
        .frame(width: width, height: size)
        .background(bg)
        .clipShape(clipShape)
        .scaleEffect(pressed ? 0.91 : 1.0)
        .animation(.easeInOut(duration: 0.08), value: pressed)
        .gesture(
            DragGesture(minimumDistance: 0)
                .updating($pressed) { _, state, _ in state = true }
                .onEnded { _ in
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    action()
                }
        )
    }

    private var labelFont: Font {
        switch label {
        case "+", "−", "×", "÷", "=":
            return .system(size: size * 0.42, weight: .light)
        case "+/-", "%":
            return .system(size: size * 0.28, weight: .medium)
        case "AC", "C":
            return .system(size: size * 0.30, weight: .medium)
        default:
            return .system(size: size * 0.38, weight: .regular)
        }
    }
}

// MARK: - Content View

struct ContentView: View {
    @StateObject private var engine = CalculatorEngine()
    @State private var theme: AppTheme = .classic
    @State private var btnShape: ButtonShape = .circle

    private let gap: CGFloat = 12
    private let hPad: CGFloat = 16

    var body: some View {
        GeometryReader { geo in
            let btnSize = (geo.size.width - hPad * 2 - gap * 3) / 4

            ZStack {
                theme.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    topBar
                        .padding(.horizontal, hPad)
                        .padding(.top, 8)

                    displayArea
                        .padding(.horizontal, hPad)
                        .frame(maxHeight: .infinity)

                    buttonGrid(size: btnSize)
                        .padding(.horizontal, hPad)
                        .padding(.bottom, max(geo.safeAreaInsets.bottom + 4, 20))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Top Bar

    private var topBar: some View {
        HStack {
            Text("Calculator")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(theme.displayFg.opacity(0.3))
                .tracking(1.5)

            Spacer()

            Button {
                let all = ButtonShape.allCases
                let next = (all.firstIndex(of: btnShape)! + 1) % all.count
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    btnShape = all[next]
                }
            } label: {
                Image(systemName: btnShape.iconName)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(theme.operatorBg)
                    .frame(width: 40, height: 40)
            }

            Button {
                let all = AppTheme.allCases
                let next = (all.firstIndex(of: theme)! + 1) % all.count
                withAnimation(.easeInOut(duration: 0.35)) {
                    theme = all[next]
                }
            } label: {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(theme.operatorBg)
                    .frame(width: 40, height: 40)
            }
        }
    }

    // MARK: Display Area

    private var displayArea: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Spacer(minLength: 0)

            historyScroll

            Spacer().frame(height: 6)

            // Expression line
            Text(engine.expressionText.isEmpty ? " " : engine.expressionText)
                .font(.system(size: 20, weight: .light))
                .foregroundColor(theme.displayFg.opacity(0.45))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)

            // Main number
            Text(engine.displayText)
                .font(.system(size: 82, weight: .thin))
                .foregroundColor(theme.displayFg)
                .lineLimit(1)
                .minimumScaleFactor(0.3)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .gesture(
                    DragGesture(minimumDistance: 30)
                        .onEnded { g in
                            if g.translation.width < -30 { engine.tap("⌫") }
                        }
                )
        }
        .padding(.bottom, 14)
    }

    private var historyScroll: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .trailing, spacing: 10) {
                    ForEach(engine.history) { entry in
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(entry.expression)
                                .font(.system(size: 13, weight: .light))
                                .foregroundColor(theme.displayFg.opacity(0.28))
                            Text(entry.result)
                                .font(.system(size: 20, weight: .light))
                                .foregroundColor(theme.displayFg.opacity(0.42))
                        }
                        .id(entry.id)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 132)
            .onChange(of: engine.history.count) { _ in
                withAnimation {
                    if let last = engine.history.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
        }
    }

    // MARK: Button Grid

    private func buttonGrid(size: CGFloat) -> some View {
        VStack(spacing: gap) {
            buttonRow([engine.acLabel, "+/-", "%", "÷"], size: size)
            buttonRow(["7", "8", "9", "×"], size: size)
            buttonRow(["4", "5", "6", "−"], size: size)
            buttonRow(["1", "2", "3", "+"], size: size)
            bottomRow(size: size)
        }
    }

    private func buttonRow(_ keys: [String], size: CGFloat) -> some View {
        HStack(spacing: gap) {
            ForEach(keys, id: \.self) { key in
                CalcButtonView(
                    label: key,
                    bg: bg(key),
                    fg: fg(key),
                    size: size,
                    shape: btnShape,
                    isWide: false,
                    action: { engine.tap(key) }
                )
            }
        }
    }

    private func bottomRow(size: CGFloat) -> some View {
        HStack(spacing: gap) {
            CalcButtonView(label: "0",  bg: bg("0"), fg: fg("0"), size: size, shape: btnShape, isWide: true,  action: { engine.tap("0") })
            CalcButtonView(label: ".",  bg: bg("."), fg: fg("."), size: size, shape: btnShape, isWide: false, action: { engine.tap(".") })
            CalcButtonView(label: "=",  bg: bg("="), fg: fg("="), size: size, shape: btnShape, isWide: false, action: { engine.tap("=") })
        }
    }

    private func bg(_ key: String) -> Color {
        switch key {
        case "AC", "C", "+/-", "%": return theme.functionBg
        case "+", "−", "×", "÷", "=": return theme.operatorBg
        default: return theme.digitBg
        }
    }

    private func fg(_ key: String) -> Color {
        switch key {
        case "AC", "C", "+/-", "%": return theme.functionFg
        case "+", "−", "×", "÷", "=": return theme.operatorFg
        default: return theme.digitFg
        }
    }
}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
