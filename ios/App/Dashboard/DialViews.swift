import SwiftUI

/// One dial in its place in a window, with whatever a finger is doing to it.
struct PlacedDial: View {
    let feed: DialFeed
    let spot: DialSpot
    let px: CGFloat

    var body: some View {
        let stage = feed.stage, id = spot.id, flight = slot.flatMap(stage.flight)
        DialBody(feed: feed, id: id, diameter: spot.d, rim: spot.rim, shift: (spot.centre.x / DesignCanvas.size.width - 0.5) * 2, small: spot.rim == 4, roll: stage.roll.flatMap { $0.slot == slot ? $0 : nil })
            .environment(\.designPixel, px * DialSpot.enlarged)
            // The reflections reach far past the dial; VoiceOver should only outline the dial.
            .contentShape(.accessibility, .circle)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Enlarges the dial")
            .accessibilityAction { stage.open(spot) }
            .modifier(TurnAction(stage: stage, slot: slot))
            .overlay { outline }
            .modifier(Ghost(isOn: slot != nil && stage.lift?.slot == slot))
            .opacity(stage.detail?.id == id ? 0 : 1)
            .modifier(Resize(scale: flight?.scale))
            .offset(x: (spot.x + (flight?.offset.width ?? 0)) * px, y: (spot.y + (flight?.offset.height ?? 0)) * px)
            .zIndex(flight == nil ? 0 : 1)
    }

    private var slot: GaugeSlot? { if case .slot(let slot) = spot.id { slot } else { nil } }

    /// While dials can be rearranged: dashes round the places it can go, solid round the one it is over.
    @ViewBuilder private var outline: some View {
        if let slot, feed.stage.lift != nil || feed.stage.isArranging {
            let unit = px * DialSpot.enlarged
            if feed.stage.lift?.target == slot {
                Circle().inset(by: -6 * unit).stroke(Luce.Lamp.ice, lineWidth: 2 * unit).shadow(color: Luce.Lamp.ice.opacity(0.6), radius: 9 * unit)
            } else if slot != .center {
                Circle().inset(by: -5.5 * unit).stroke(Color(dark: 0xcadbd0, light: 0x525b54, opacity: 0.53, lightOpacity: 0.8), style: StrokeStyle(lineWidth: unit, dash: [3 * unit, 3 * unit]))
            }
        }
    }

    /// The faint place a carried dial came from. Grouped so it fades as one picture, but only then.
    private struct Ghost: ViewModifier {
        let isOn: Bool
        func body(content: Content) -> some View {
            if isOn { content.compositingGroup().opacity(0.2) } else { content }
        }
    }

    /// Scales a dial only during a swap: even a scale of 1 moves a dial at rest by a fraction of a pixel.
    private struct Resize: ViewModifier {
        let scale: Double?
        func body(content: Content) -> some View {
            if let scale { content.scaleEffect(scale) } else { content }
        }
    }

    private struct TurnAction: ViewModifier {
        let stage: DialStage
        let slot: GaugeSlot?
        func body(content: Content) -> some View {
            if let slot {
                content
                    .accessibilityAdjustableAction { stage.turnOnce(slot, by: $0 == .increment ? 1 : -1) }
                    .accessibilityActions {
                        ForEach(GaugeSlot.settingsOrder.filter { $0 != slot }, id: \.self) { other in
                            Button("Swap with \(other.name.lowercased())") { stage.swapStacks(slot, other) }
                        }
                    }
            } else { content }
        }
    }
}

/// Any dial's rim, glass and face at any size.
struct DialBody: View {
    let feed: DialFeed
    let id: DialID
    let diameter, rim, shift: Double
    let small: Bool
    var roll: DialRoll?

    var body: some View {
        let kind = roll?.to ?? kind
        DialFrame(diameter: diameter, light: feed.light, shift: shift, isMoving: feed.isMoving, style: style(kind), rim: rim,
                  isAlert: kind != nil && feed.warning?.gauge == kind,
                  drum: roll.map { roll in AnyView(Drum(roll: roll, light: feed.light, from: (style(roll.from), face(roll.from)), to: (style(roll.to), face(roll.to)))) }) {
            face(kind)
        }
    }

    private var kind: GaugeKind? {
        switch id {
        case .slot(let slot): feed.layout[slot]
        case .gauge(let kind): kind
        case .tripComputer, .score: nil
        }
    }

    private func style(_ kind: GaugeKind?) -> GlassStyle {
        if small, kind == .trip, feed.warning != nil { return .warning }
        return kind?.glass ?? (id == .score ? .score : .dark)
    }

    private func face(_ kind: GaugeKind?) -> AnyView {
        guard let kind else { return id == .score ? AnyView(ScoreFace(text: feed.text)) : AnyView(TripComputerFace(text: feed.text)) }
        guard case .slot(let slot) = id else { return AnyView(GaugeFace(kind: kind, feed: feed)) }
        let deck = feed.layout.deck(slot)
        return AnyView(ZStack {
            GaugeFace(kind: kind, feed: feed, small: small)
            DeckDots(count: deck.count, current: deck.firstIndex(of: kind) ?? 0, small: small).equatable()
        })
    }
}

/// Which dial of its stack a slot is showing.
private struct DeckDots: View, Equatable {
    let count, current: Int
    let small: Bool
    var body: some View {
        DialCanvas { c in
            for i in 0..<count {
                c.fill(Dial.circle(CGPoint(x: 150 + (Double(i) - Double(count - 1) / 2) * 18, y: 290), small ? 6 : 3.5), with: .color(i == current ? Color(dark: 0xfee678, light: 0x9b6416) : Color(hex: 0x87928b, opacity: 0.4)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The two faces of a turning dial, seen in perspective through the glass.
private struct Drum: View {
    let roll: DialRoll
    let light: GlassLight
    let from, to: (style: GlassStyle, face: AnyView)
    @Environment(\.designPixel) private var px

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, r = w / 2, turned = WebMath.clamp(roll.angle, -90, 90), share = turned / 90, lit = sin(.pi * abs(share))
            ZStack {
                Color(hex: 0x050708)
                side(from, at: turned, radius: r)
                side(to, at: turned + Double(roll.direction) * 90, radius: r)
                // Darker towards the rim, as a curved surface is.
                RadialGradient(stops: [.init(color: .clear, location: 0.4), .init(color: .black.opacity(0.4), location: 0.72), .init(color: .black.opacity(0.867), location: 1)], center: .center, startRadius: 0, endRadius: r * 2.0.squareRoot())
                    .opacity(lit)
                // A band of light crosses with the turn.
                LinearGradient(stops: [.init(color: light.color.opacity(0), location: 0.34), .init(color: light.color.opacity(0.1), location: 0.45), .init(color: light.color.opacity(0.26), location: 0.5), .init(color: light.color.opacity(0.1), location: 0.55), .init(color: light.color.opacity(0), location: 0.66)],
                               startPoint: .leading, endPoint: .trailing)
                    .frame(width: w * 1.5, height: w)
                    .offset(x: share * r * 1.5)
                    .opacity(lit)
            }
            .frame(width: w, height: w)
        }
    }

    @ViewBuilder private func side(_ side: (style: GlassStyle, face: AnyView), at degrees: Double, radius r: Double) -> some View {
        let back = r * (1 + 0.12 * sin(.pi * min(1, abs(roll.angle) / 90))), eye = r * 4.4, a = degrees * .pi / 180
        // Hidden once it faces away.
        if cos(a) * (eye + back) > r {
            ZStack { GlassBase(px: px, style: side.style); side.face }
                .frame(width: 2 * r, height: 2 * r)
                .clipShape(.circle)
                .projectionEffect(Self.projection(angle: a, radius: r, back: back, eye: eye))
        }
    }

    /// Out to the drum's surface, round with it, back behind the glass, then into perspective.
    private static func projection(angle: Double, radius r: Double, back: Double, eye: Double) -> ProjectionTransform {
        var t = CATransform3DMakeTranslation(-r, -r, r)
        t = CATransform3DConcat(t, CATransform3DMakeRotation(angle, 0, 1, 0))
        t = CATransform3DConcat(t, CATransform3DMakeTranslation(0, 0, -back))
        var perspective = CATransform3DIdentity
        perspective.m34 = -1 / eye
        t = CATransform3DConcat(t, perspective)
        return ProjectionTransform(CATransform3DConcat(t, CATransform3DMakeTranslation(r, r, 0)))
    }
}

/// The dial held up large, over a slightly dimmed dash.
struct EnlargedDial: View {
    let model: DashboardModel
    let detail: DialDetail
    let px: CGFloat

    var body: some View {
        let size = DialDetail.size, source = detail.source, centre = DialDetail.centre(for: source.centre), k = 1 - detail.progress
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.08 * detail.presence).padding(-200 * px)
            DialBody(feed: model.feeds(model.window).dials[detail.id]!, id: detail.id, diameter: size, rim: source.rim * size / source.width, shift: 0, small: false)
                .environment(\.designPixel, px)
                .background { Circle().fill(.black.opacity(0.53)).padding(3.5 * px).blur(radius: 10 * px).offset(y: 11 * px).opacity(detail.presence) }
                .contentShape(.accessibility, .circle)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Closes the enlarged dial")
                .accessibilityAction { model.stage.close() }
                .scaleEffect(1 + (source.width / size - 1) * k)
                .offset(x: (centre.x - size / 2 + (source.centre.x - centre.x) * k) * px, y: (centre.y - size / 2 + (source.centre.y - centre.y) * k) * px)
            Text(title.uppercased())
                .font(.system(size: 12 * px))
                .tracking(1.4 * px)
                .foregroundStyle(Color(dark: 0xcacaca, light: 0x242b26))
                .fixedSize()
                .padding(.horizontal, 6 * px)
                .padding(.vertical, 2 * px)
                .background(Color(dark: 0x202727, light: 0xf3f1e8, opacity: 0.79, lightOpacity: 0.9), in: .rect(cornerRadius: 4 * px))
                .frame(width: size * px)
                .offset(x: (centre.x - size / 2) * px, y: (centre.y - size / 2 - 26) * px)
                .opacity(detail.titleOpacity)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
        .onTapGesture { model.stage.close() }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { model.stage.close() }
    }

    private var title: String {
        switch detail.id {
        case .slot(let slot): model.layout[slot].name
        case .gauge(let kind): kind.name
        case .tripComputer: "Session trip computer"
        case .score: "Drive School score"
        }
    }
}

/// A line of help near the top while dials are being rearranged.
struct ArrangeTip: View {
    let text: String
    let px: CGFloat
    var body: some View {
        Text(text)
            .font(.system(size: 11 * px))
            .foregroundStyle(Color(hex: 0xdbe6e0))
            .padding(.horizontal, 11 * px)
            .padding(.vertical, 5 * px)
            .background(Color(hex: 0x131d19, opacity: 0.91), in: .rect(cornerRadius: 12 * px))
            .overlay(RoundedRectangle(cornerRadius: 12 * px).strokeBorder(Color(hex: 0x6e8c7d), lineWidth: px))
            .frame(width: DesignCanvas.size.width * px)
            .offset(y: 48 * px)
            .allowsHitTesting(false)
    }
}

/// The dial under the finger, on its way to another place.
struct CarriedDial: View {
    let model: DashboardModel
    let px: CGFloat

    var body: some View {
        if let lift = model.stage.lift {
            let spot = DialSpot.slot(lift.slot)
            ZStack(alignment: .topLeading) {
                DialBody(feed: model.feeds(.drive).dials[spot.id]!, id: spot.id, diameter: spot.d, rim: spot.rim, shift: (spot.centre.x / DesignCanvas.size.width - 0.5) * 2, small: spot.rim == 4)
                    .environment(\.designPixel, px * DialSpot.enlarged)
                    .background { Circle().fill(.black.opacity(0.6)).blur(radius: 16 * px).offset(y: 12 * px) }
                    .compositingGroup()
                    .opacity(0.95)
                    .scaleEffect(1.06)
                    .offset(x: (spot.x + lift.offset.width) * px, y: (spot.y + lift.offset.height) * px)
                ArrangeTip(text: "Drop onto another dial to swap stacks", px: px)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
