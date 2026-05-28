import SwiftUI
import Combine

// --- 1. RGB Math & Curated Palettes ---
// We use a custom RGB struct so we can mathematically blend colors during transitions
struct RGB {
    let r, g, b: Double
    var color: Color { Color(red: r, green: g, blue: b) }
    
    // Interpolates between two colors
    func blended(with other: RGB, amount: Double) -> RGB {
        RGB(
            r: r + (other.r - r) * amount,
            g: g + (other.g - g) * amount,
            b: b + (other.b - b) * amount
        )
    }
}

struct VisualizerPalette {
    let name: String
    let colors: [RGB]
}

let PremiumPalettes = [
    VisualizerPalette(name: "Neon Tech", colors: [
        RGB(r: 0.0, g: 0.85, b: 1.0), RGB(r: 1.0, g: 0.0, b: 0.55), RGB(r: 0.6, g: 0.0, b: 1.0)
    ]),
    VisualizerPalette(name: "Acid Sky", colors: [
        RGB(r: 0.25, g: 1.0, b: 0.0), RGB(r: 0.55, g: 0.1, b: 1.0), RGB(r: 1.0, g: 0.0, b: 0.8)
    ]),
    VisualizerPalette(name: "Solar Flare", colors: [
        RGB(r: 1.0, g: 0.3, b: 0.0), RGB(r: 1.0, g: 0.85, b: 0.0), RGB(r: 0.2, g: 0.1, b: 0.9), RGB(r: 1.0, g: 0.95, b: 0.6)
    ]),
    VisualizerPalette(name: "Cyberpunk Desert", colors: [
        RGB(r: 0.0, g: 0.95, b: 0.75), RGB(r: 1.0, g: 0.4, b: 0.1), RGB(r: 0.5, g: 0.0, b: 0.6), RGB(r: 1.0, g: 0.8, b: 0.3)
    ]),
    VisualizerPalette(name: "Vibrant Horizon", colors: [
        RGB(r: 0.05, g: 0.2, b: 1.0), RGB(r: 0.0, g: 1.0, b: 0.8), RGB(r: 1.0, g: 0.5, b: 0.7), RGB(r: 1.0, g: 0.7, b: 0.5)
    ]),
    VisualizerPalette(name: "Synthwave Sunset", colors: [
        RGB(r: 1.0, g: 0.0, b: 0.9), RGB(r: 0.0, g: 1.0, b: 1.0), RGB(r: 1.0, g: 0.5, b: 0.0), RGB(r: 0.3, g: 0.0, b: 0.8)
    ]),
    VisualizerPalette(name: "Arctic Aurora", colors: [
        RGB(r: 0.4, g: 0.9, b: 1.0), RGB(r: 0.0, g: 0.9, b: 0.4), RGB(r: 0.5, g: 0.2, b: 0.9)
    ]),
    VisualizerPalette(name: "Molten Core", colors: [
        RGB(r: 0.9, g: 0.0, b: 0.15), RGB(r: 1.0, g: 0.8, b: 0.0), RGB(r: 1.0, g: 0.2, b: 0.1), RGB(r: 0.8, g: 0.3, b: 0.0)
    ]),
    VisualizerPalette(name: "Tropical Pop", colors: [
        RGB(r: 1.0, g: 0.1, b: 0.6), RGB(r: 0.6, g: 1.0, b: 0.1), RGB(r: 0.0, g: 0.8, b: 0.9), RGB(r: 1.0, g: 0.7, b: 0.0)
    ]),
    VisualizerPalette(name: "Galactic Orchid", colors: [
        RGB(r: 0.4, g: 0.0, b: 0.8), RGB(r: 1.0, g: 0.2, b: 0.8), RGB(r: 0.2, g: 0.7, b: 1.0), RGB(r: 1.0, g: 0.9, b: 0.1)
    ])
]

// --- 2. The Shock Absorber & Kinetic Engine ---
class AudioSmoother {
    var bass: CGFloat = 0.0
    var mids: CGFloat = 0.0
    var treble: CGFloat = 0.0
    
    var drivenTime: CGFloat = 0.0
    private var lastFrameTime: Double = 0.0
    private var currentSpeed: CGFloat = 0.0
    
    func update(rawBands: [Float], currentTime: Double, sensitivity: CGFloat) {
        if lastFrameTime == 0 { lastFrameTime = currentTime }
        let delta = CGFloat(currentTime - lastFrameTime)
        lastFrameTime = currentTime
        
        guard rawBands.count >= 3 else { return }
        
        let rawBass = CGFloat(rawBands[0]) * sensitivity
        let rawMids = CGFloat(rawBands[1]) * sensitivity
        let rawTreble = CGFloat(rawBands[2]) * sensitivity
        
        bass += (rawBass - bass) * 0.15
        mids += (rawMids - mids) * 0.15
        treble += (rawTreble - treble) * 0.15
        
        let totalVolume = bass + mids + treble
        let gateThreshold: CGFloat = 0.12
        
        var targetSpeed: CGFloat = 0.0
        
        if totalVolume > gateThreshold {
            let excessVolume = totalVolume - gateThreshold
            targetSpeed = pow(excessVolume, 2.0) * 3.5
            targetSpeed = min(targetSpeed, 4.0)
        } else {
            targetSpeed = 0.0
        }
        
        let easeFactor = (targetSpeed > currentSpeed) ? 0.40 : 0.08
        currentSpeed += (targetSpeed - currentSpeed) * easeFactor
        
        drivenTime += delta * currentSpeed
    }
}

// --- 3. Main View ---
struct ContentView: View {
    @StateObject private var audioManager = AudioManager()
    @State private var smoother = AudioSmoother()
    
    // UI State
    @State private var globalSensitivity: CGFloat = 2.8
    @State private var isUiVisible: Bool = true
    @State private var uiVisibilityTask: Task<Void, Never>?
    
    // Transition & Palette State
    @State private var currentPaletteIndex: Int = Int.random(in: 0..<PremiumPalettes.count)
    @State private var previousPaletteIndex: Int = 0
    @State private var paletteTransitionStartTime: Double = 0.0
    
    @State private var isAutoShuffleEnabled: Bool = true
    @State private var isRainbowMode: Bool = false
    
    // Auto-shuffle Timer (120 seconds)
    let paletteTimer = Timer.publish(every: 120, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            // --- THE VISUALIZER CANVAS ---
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    let currentTime = timeline.date.timeIntervalSinceReferenceDate
                    smoother.update(rawBands: audioManager.frequencyBands, currentTime: currentTime, sensitivity: globalSensitivity)
                    drawVisualizer(context: &context, size: size, currentTime: currentTime)
                }
            }
            .ignoresSafeArea()
            .clipped()
            
            // --- THE UI OVERLAY ---
            VStack {
                Spacer()
                
                HStack(alignment: .bottom) {
                    // LEFT: Sensitivity Control
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MIC SENSITIVITY: \(String(format: "%.1f", globalSensitivity))x")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.8))
                        
                        Slider(value: $globalSensitivity, in: 0.5...10.0)
                            .tint(.white)
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.5)))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.2), lineWidth: 1))
                    .frame(width: 250)
                    .padding(30)
                    
                    Spacer()
                    
                    // RIGHT: Color Palette Controls
                    VStack(alignment: .trailing, spacing: 12) {
                        Text(isRainbowMode ? "PALETTE: RAINBOW MODE" : "PALETTE: \(PremiumPalettes[currentPaletteIndex].name.uppercased())")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.8)) // Matched color opacity perfectly
                        
                        HStack(spacing: 16) {
                            // Previous Palette
                            Button(action: {
                                isRainbowMode = false
                                triggerPaletteChange(to: (currentPaletteIndex - 1 + PremiumPalettes.count) % PremiumPalettes.count)
                            }) {
                                Image(systemName: "backward.fill")
                            }
                            
                            // Next Palette
                            Button(action: {
                                isRainbowMode = false
                                triggerPaletteChange(to: (currentPaletteIndex + 1) % PremiumPalettes.count)
                            }) {
                                Image(systemName: "forward.fill")
                            }
                            
                            Divider()
                                .frame(height: 16)
                                .background(Color.white.opacity(0.4))
                            
                            // Auto-Shuffle Toggle
                            Button(action: { isAutoShuffleEnabled.toggle() }) {
                                Image(systemName: "shuffle")
                                    .foregroundColor(isAutoShuffleEnabled ? .green : .white.opacity(0.4))
                            }
                            
                            // Rainbow Mode Toggle
                            Button(action: { isRainbowMode.toggle() }) {
                                Image(systemName: "camera.filters")
                                    .foregroundColor(isRainbowMode ? .cyan : .white.opacity(0.4))
                            }
                        }
                        .font(.system(size: 16, weight: .bold))
                        .buttonStyle(.plain)
                        .foregroundColor(.white)
                    }
                    .padding(20)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.5)))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.2), lineWidth: 1))
                    .padding(30)
                }
            }
            .opacity(isUiVisible ? 1.0 : 0.0)
        }
        .onContinuousHover { _ in wakeUpUI() }
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in wakeUpUI() })
        .onReceive(paletteTimer) { _ in
            guard isAutoShuffleEnabled && !isRainbowMode else { return }
            var nextIndex = currentPaletteIndex
            while nextIndex == currentPaletteIndex {
                nextIndex = Int.random(in: 0..<PremiumPalettes.count)
            }
            triggerPaletteChange(to: nextIndex)
        }
        .onAppear {
            previousPaletteIndex = currentPaletteIndex
            audioManager.requestPermissionAndStart()
            wakeUpUI()
        }
        .frame(minWidth: 800, minHeight: 600)
    }
    
    // Setup state to trigger the canvas crossfade math
    private func triggerPaletteChange(to newIndex: Int) {
        previousPaletteIndex = currentPaletteIndex
        currentPaletteIndex = newIndex
        paletteTransitionStartTime = Date().timeIntervalSinceReferenceDate
    }
    
    private func wakeUpUI() {
        withAnimation(.easeOut(duration: 0.2)) { isUiVisible = true }
        uiVisibilityTask?.cancel()
        uiVisibilityTask = Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000) // 3 seconds
            if !Task.isCancelled {
                await MainActor.run {
                    withAnimation(.easeIn(duration: 1.0)) { isUiVisible = false }
                }
            }
        }
    }
    
    private func drawVisualizer(context: inout GraphicsContext, size: CGSize, currentTime: Double) {
        let timeF = smoother.drivenTime
        let bass = smoother.bass
        let mids = smoother.mids
        let treble = smoother.treble
        
        let centerX = size.width / 2.0
        let centerY = size.height / 2.0
        
        // --- TRANSITION MATH ---
        let transitionDuration = 1.5 // Seconds to crossfade
        let timeSinceTransition = currentTime - paletteTransitionStartTime
        let rawProgress = min(1.0, max(0.0, timeSinceTransition / transitionDuration))
        let transitionProgress = rawProgress * rawProgress * (3.0 - 2.0 * rawProgress)
        
        let prevPalette = PremiumPalettes[previousPaletteIndex].colors
        let targetPalette = PremiumPalettes[currentPaletteIndex].colors
        
        func getPaletteColor(at index: Int) -> Color {
            if transitionProgress >= 1.0 {
                return targetPalette[index % targetPalette.count].color
            } else {
                let c1 = prevPalette[index % prevPalette.count]
                let c2 = targetPalette[index % targetPalette.count]
                return c1.blended(with: c2, amount: transitionProgress).color
            }
        }
        
        // --- DYNAMIC AMBIENT BACKGROUND ---
        let bgHue = Double((timeF * 0.02).truncatingRemainder(dividingBy: 1.0))
        if isRainbowMode {
            let bgBrightness = min(1.0, Double(0.05 + (bass * 0.1)))
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hue: bgHue, saturation: 0.9, brightness: bgBrightness)))
        } else {
            let bgBaseColor = getPaletteColor(at: 0)
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(bgBaseColor.opacity(0.04 + Double(bass * 0.06))))
        }
        
        // ==========================================
        // --- A. BACKGROUND ORBS ---
        // ==========================================
        let numLavaOrbs = 8
        for i in 0..<numLavaOrbs {
            let seed = CGFloat(i)
            
            if (bass + 0.05) * 2.5 < abs(sin(seed * 12.34)) { continue }
            
            let orbX = centerX + cos(timeF * 0.15 + seed * 2.0) * (size.width * 0.4)
            let orbY = centerY + sin(timeF * 0.1 + seed * 3.0) * (size.height * 0.4)
            let orbSize = 400.0 + (sin(timeF * 0.5 + seed) * 150.0) + (bass * 400.0)
            let orbRect = CGRect(x: orbX - orbSize / 2.0, y: orbY - orbSize / 2.0, width: orbSize, height: orbSize)
            
            let orbColor: Color
            if isRainbowMode {
                let orbHue = Double((bgHue + Double(seed) * 0.08).truncatingRemainder(dividingBy: 1.0))
                orbColor = Color(hue: orbHue, saturation: 0.9, brightness: 0.25).opacity(0.6)
            } else {
                orbColor = getPaletteColor(at: i).opacity(0.4)
            }
            
            context.fill(Path(ellipseIn: orbRect), with: .color(orbColor))
        }
        
        context.addFilter(.blur(radius: treble * 10.0))
        context.blendMode = .plusLighter
        
        // ==========================================
        // --- B. RIBBONS ---
        // ==========================================
        let numRibbons = 12
        for i in 0..<numRibbons {
            let seed = CGFloat(i)
            if (mids + 0.05) * 2.5 < abs(sin(seed * 45.67)) { continue }
            
            let startY = centerY + sin(timeF * 0.6 + seed) * (size.height * 0.5)
            let endY = centerY + cos(timeF * 0.5 + seed * 1.5) * (size.height * 0.5)
            let amplitude = 400.0 + bass * 300.0
            let dynamicThickness = (1.0 + pow(abs(cos(seed * 2.2)), 3.0) * 15.0) + (mids * (5.0 + seed * 2.0))
            
            let backColor: Color
            let frontColor: Color
            
            if isRainbowMode {
                let ribbonHue = Double((timeF * 0.05 + seed * 0.1).truncatingRemainder(dividingBy: 1.0))
                backColor = Color(hue: ribbonHue, saturation: 1.0, brightness: min(1.0, Double(0.2 + mids * 0.3))).opacity(0.4)
                frontColor = Color(hue: ribbonHue, saturation: 0.6, brightness: min(1.0, Double(0.6 + mids * 0.6))).opacity(0.8)
            } else {
                let pColor = getPaletteColor(at: i + 1)
                backColor = pColor.opacity(0.25)
                frontColor = pColor.opacity(0.6)
            }
            
            var backPath = Path()
            backPath.move(to: CGPoint(x: -50, y: startY))
            backPath.addCurve(to: CGPoint(x: size.width + 50, y: endY),
                              control1: CGPoint(x: size.width * 0.33, y: startY + sin(timeF * 0.9 + seed + .pi) * amplitude),
                              control2: CGPoint(x: size.width * 0.66, y: endY + cos(timeF * 0.7 + seed + .pi) * amplitude))
            context.stroke(backPath, with: .color(backColor), lineWidth: dynamicThickness * 0.6)
            
            var frontPath = Path()
            frontPath.move(to: CGPoint(x: -50, y: startY))
            frontPath.addCurve(to: CGPoint(x: size.width + 50, y: endY),
                               control1: CGPoint(x: size.width * 0.33, y: startY + sin(timeF * 0.9 + seed) * amplitude),
                               control2: CGPoint(x: size.width * 0.66, y: endY + cos(timeF * 0.7 + seed) * amplitude))
            context.stroke(frontPath, with: .color(frontColor), lineWidth: dynamicThickness)
        }
        
        // ==========================================
        // --- C. LAYER 1: SWARM ---
        // ==========================================
        let numOrbitals = 55
        for i in 0..<numOrbitals {
            let seed = CGFloat(i)
            let isSquare = (Int(seed) % 2 == 0)
            let dynamicFrequency = isSquare ? bass : treble
            if (dynamicFrequency + 0.02) * 3.0 < abs(sin(seed * 89.12)) { continue }
            
            let speed = 0.4 + (sin(seed) * 0.5)
            let maxRadius = max(size.width, size.height) * 0.65
            let distance = (20.0 + abs(cos(seed * 2.0)) * maxRadius) + (mids * 300.0)
            
            let angle = (seed * 1.5) + (timeF * speed)
            let x = centerX + cos(angle) * distance
            let y = centerY + sin(angle) * distance
            
            let vx = x - (centerX + cos((seed * 1.5) + ((timeF - 0.01) * speed)) * distance)
            let vy = y - (centerY + sin((seed * 1.5) + ((timeF - 0.01) * speed)) * distance)
            let mag = sqrt(vx * vx + vy * vy)
            let dirX = mag > 0.01 ? -vx / mag : 0.0
            let dirY = mag > 0.01 ? -vy / mag : 0.0
            
            let sizeMultiplier = pow(abs(sin(seed * 4.0)), 4.0)
            let dynamicSize = (5.0 + (sizeMultiplier * 120.0)) + ((isSquare ? bass : treble) * 150.0 * sizeMultiplier)
            
            let shapeColor: Color
            let electricityColor: Color
            if isRainbowMode {
                let shapeHue = Double((seed * 0.03 + timeF * 0.1).truncatingRemainder(dividingBy: 1.0))
                shapeColor = Color(hue: shapeHue, saturation: 0.9, brightness: min(1.0, Double(0.5 + bass * 0.5)))
                electricityColor = Color(hue: shapeHue, saturation: 0.5, brightness: 1.0)
            } else {
                shapeColor = getPaletteColor(at: Int(seed))
                electricityColor = getPaletteColor(at: Int(seed) + 1)
            }
            
            let numSparks = Int(min((treble + 0.01) * 26.0, 14.0))
            if numSparks > 0 {
                for j in 0..<numSparks {
                    let sparkSeed = CGFloat(j) + seed * 100.0
                    let life = pow(abs(cos(sparkSeed * 0.5 + timeF * 6.0)), 4.0)
                    let jitter = 15.0 * (1.0 - life)
                    
                    let sparkX = x + (dirX * life * (30.0 + treble * 400.0)) + (cos(sparkSeed * 30.0 + timeF * 20.0) * jitter)
                    let sparkY = y + (dirY * life * (30.0 + treble * 400.0)) + (sin(sparkSeed * 40.0 + timeF * 25.0) * jitter)
                    
                    let sparkSize = 1.5 + life * 5.0
                    context.fill(Path(ellipseIn: CGRect(x: sparkX - sparkSize / 2.0, y: sparkY - sparkSize / 2.0, width: sparkSize, height: sparkSize)),
                                 with: .color(electricityColor.opacity(Double(life * 0.8))))
                }
            }
            
            let rect = CGRect(x: x - dynamicSize / 2.0, y: y - dynamicSize / 2.0, width: dynamicSize, height: dynamicSize)
            if isSquare {
                var diamondContext = context
                diamondContext.translateBy(x: x, y: y)
                diamondContext.rotate(by: .radians(timeF + seed))
                diamondContext.fill(Path(CGRect(x: -dynamicSize / 2.0, y: -dynamicSize / 2.0, width: dynamicSize, height: dynamicSize)), with: .color(shapeColor.opacity(0.5)))
            } else {
                context.stroke(Path(ellipseIn: rect), with: .color(shapeColor), lineWidth: 1.0 + (mids * 10.0))
            }
        }
        
        // ==========================================
        // --- C.5 LAYER 1.5: CENTER SQUARES ---
        // ==========================================
        let numCenterSquares = 5 // Dedicated group of squares close to the middle
        for i in 0..<numCenterSquares {
            let seed = CGFloat(i + 500) // Offset seed so they look unique
            
            // Only gate these slightly so they are almost always visible
            if (bass + 0.05) * 4.0 < abs(sin(seed * 77.77)) { continue }
            
            let speed = 0.5 + (sin(seed) * 0.6)
            // Much smaller distance math to keep them strictly near the center
            let distance = (15.0 + abs(cos(seed * 2.5)) * 60.0) + (mids * 120.0)
            
            let angle = (seed * 2.2) + (timeF * speed)
            let x = centerX + cos(angle) * distance
            let y = centerY + sin(angle) * distance
            
            let sizeMultiplier = pow(abs(cos(seed * 3.0)), 2.0)
            let dynamicSize = (10.0 + (sizeMultiplier * 60.0)) + (bass * 100.0 * sizeMultiplier)
            
            let shapeColor: Color
            if isRainbowMode {
                let shapeHue = Double((seed * 0.05 + timeF * 0.15).truncatingRemainder(dividingBy: 1.0))
                shapeColor = Color(hue: shapeHue, saturation: 0.9, brightness: min(1.0, Double(0.6 + bass * 0.4)))
            } else {
                shapeColor = getPaletteColor(at: Int(seed) % PremiumPalettes[currentPaletteIndex].colors.count)
            }
            
            var centerSquareContext = context
            centerSquareContext.translateBy(x: x, y: y)
            centerSquareContext.rotate(by: .radians(timeF * 1.5 + seed))
            centerSquareContext.fill(Path(CGRect(x: -dynamicSize / 2.0, y: -dynamicSize / 2.0, width: dynamicSize, height: dynamicSize)), with: .color(shapeColor.opacity(0.7)))
        }
        
        // ==========================================
        // --- D. LAYER 2: FLYING PHYSICS CIRCLES ---
        // ==========================================
        let numPhysicsShapes = 35
        let trailLength = 5
        
        for i in 0..<numPhysicsShapes {
            let seed = CGFloat(i + 100)
            
            if (treble + 0.04) * 3.5 < abs(sin(seed * 34.56)) { continue }
            
            let speedX = 0.3 + (sin(seed * 1.1) * 0.4)
            let bounceSpeed = 0.9 + (cos(seed * 0.7) * 0.6)
            let dynamicBounceHeight = ((size.height * 0.4) + (sin(seed) * 200.0)) + (bass * 400.0)
            
            let headX = centerX + (sin(timeF * speedX + seed) * (size.width * 0.45)) + (cos(timeF * 5.0 + seed) * (mids * 120.0))
            let headY = size.height - (abs(cos(timeF * bounceSpeed + seed)) * dynamicBounceHeight)
            
            let prevX = centerX + (sin((timeF - 0.01) * speedX + seed) * (size.width * 0.45)) + (cos((timeF - 0.01) * 5.0 + seed) * (mids * 120.0))
            let prevY = size.height - (abs(cos((timeF - 0.01) * bounceSpeed + seed)) * dynamicBounceHeight)
            
            let vx = headX - prevX
            let vy = headY - prevY
            let mag = sqrt(vx * vx + vy * vy)
            let dirX = mag > 0.01 ? -vx / mag : 0.0
            let dirY = mag > 0.01 ? -vy / mag : 0.0
            
            for trailStep in (0..<trailLength).reversed() {
                let stepF = CGFloat(trailStep)
                let historicTime = timeF - (stepF * 0.04)
                
                let x = centerX + (sin(historicTime * speedX + seed) * (size.width * 0.45)) + (cos(historicTime * 5.0 + seed) * (mids * 120.0))
                let y = size.height - (abs(cos(historicTime * bounceSpeed + seed)) * dynamicBounceHeight)
                
                let sizeMultiplier = pow(abs(cos(seed * 5.0)), 3.0)
                let dynamicSize = (4.0 + (sizeMultiplier * 80.0)) + (treble * 100.0 * sizeMultiplier)
                let trailSize = dynamicSize * (1.0 - (stepF / CGFloat(trailLength)))
                let opacity = (1.0 - (stepF / CGFloat(trailLength))) * 0.7
                
                let physicsShapeColor: Color
                let sparkColor: Color
                if isRainbowMode {
                    let shapeHue = Double((seed * 0.04 + historicTime * 0.12).truncatingRemainder(dividingBy: 1.0))
                    physicsShapeColor = Color(hue: shapeHue, saturation: 1.0, brightness: min(1.0, Double(0.5 + bass * 0.5)))
                    sparkColor = Color(hue: shapeHue, saturation: 0.5, brightness: 1.0)
                } else {
                    physicsShapeColor = getPaletteColor(at: Int(seed) + 2)
                    sparkColor = getPaletteColor(at: Int(seed) + 3)
                }
                
                context.fill(Path(ellipseIn: CGRect(x: x - trailSize / 2.0, y: y - trailSize / 2.0, width: trailSize, height: trailSize)),
                             with: .color(physicsShapeColor.opacity(opacity)))
                
                if trailStep == 0 {
                    let numPhysSparks = Int(min((treble + 0.015) * 40.0, 20.0))
                    if numPhysSparks > 0 {
                        for j in 0..<numPhysSparks {
                            let sparkSeed = CGFloat(j) + seed * 200.0
                            let life = pow(abs(cos(sparkSeed * 0.4 + timeF * 5.0)), 4.0)
                            let physJitter = 20.0 * (1.0 - life)
                            
                            let sparkX = headX + (dirX * life * (50.0 + treble * 500.0)) + (cos(sparkSeed * 35.0 + timeF * 25.0) * physJitter)
                            let sparkY = headY + (dirY * life * (50.0 + treble * 500.0)) + (sin(sparkSeed * 45.0 + timeF * 30.0) * physJitter)
                            
                            let sparkSize = 1.0 + life * 4.0
                            context.fill(Path(ellipseIn: CGRect(x: sparkX - sparkSize / 2.0, y: sparkY - sparkSize / 2.0, width: sparkSize, height: sparkSize)),
                                         with: .color(sparkColor.opacity(Double(life * 0.9))))
                        }
                    }
                }
            }
        }
    }
}
