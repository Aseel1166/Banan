import SwiftUI
import SwiftData


struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = HomeViewModel()
    @State private var showSettings = false

    var onSelectSession: (HomeSession) -> Void = { _ in }
    private let accentBlue = Color("AZURE")

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 28) {
                        headerSection
                        cardsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .padding(.bottom, 24 + 110) // extra room below lifts the content higher
                    // Fills the screen so the content sits in the middle, and still scrolls on small screens.
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background { HomeBackground() }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(accentBlue)
                            .frame(width: 46, height: 46)
                            .background(Color(.systemBackground), in: Circle())
                            .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("الإعدادات")
                }
            }
            .sheet(isPresented: $viewModel.showQR) {
                QRCodeSheet(
                    roomID: viewModel.lastSession?.id.uuidString ?? UUID().uuidString,
                    onStart: {
                        if let session = viewModel.lastSession {
                            onSelectSession(session)
                        }
                    }
                )
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView()
                }
                // Pages pushed inside the sheet take their layout direction from the stack,
                // so it has to be set here and not only on SettingsView.
                .environment(\.layoutDirection, .rightToLeft)
            }
            .onAppear {
                viewModel.configure(context: modelContext)
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var headerSection: some View {
        VStack(spacing: 10) {
            Text("ابدأ المحادثة")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("اختر الطريقة المناسبة لبدء المحادثة")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Chat bubble cards

    /// Two chat bubbles that lean to opposite sides, like a conversation.
    private var cardsSection: some View {
        VStack(spacing: 20) {
            qrCard
                .padding(.trailing, 12)

            sameDeviceCard
                .padding(.leading, 12)
        }
    }

    private var qrCard: some View {
        Button {
            _ = viewModel.openQR()
        } label: {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("محادثة عبر QR code")
                            .font(.title2.bold())

                        Text("اعرض الكود أو امسحه، وكل واحد يكتب من جواله.")
                            .font(.callout)
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    qrBadge
                }

                Divider()
                    .overlay(Color.white.opacity(0.3))

                HStack {
                    Text("عرض / مسح رمز QR code")
                        .font(.subheadline.weight(.semibold))

                    Spacer()

                    Image(systemName: "chevron.left")
                        .font(.caption.weight(.bold))
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 30)
            .padding(.bottom, BubbleShape.tailHeight)
            .background { BubbleShape(tail: .bottomLeft).fill(accentBlue) }
        }
        .buttonStyle(BubbleButtonStyle())
        .accessibilityElement(children: .combine)
    }

    private var sameDeviceCard: some View {
        Button {
            if let session = viewModel.startSession(method: .sameDevice) {
                onSelectSession(session)
            }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("لشخصين في جوال واحد")
                        .font(.title2.bold())
                        .foregroundStyle(.primary)

                    Text("تحدثا وجهاً لوجه، واقلبا الشاشة والكيبورد بضغطة.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                PhoneIllustration()
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 30)
            .padding(.bottom, BubbleShape.tailHeight)
            .background {
                BubbleShape(tail: .bottomRight)
                    .fill(HomeBackground.bubbleWhite)
                    .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
            }
        }
        .buttonStyle(BubbleButtonStyle())
        .accessibilityElement(children: .combine)
    }

    private var qrBadge: some View {
        Image(systemName: "qrcode")
            .font(.system(size: 50))
            .foregroundStyle(Color(red: 0.16, green: 0.29, blue: 0.50))
            .frame(width: 84, height: 84)
            .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: - Background

/// A soft blue background with two big, lighter circles.
private struct HomeBackground: View {
    private static func dynamic(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(UIColor { traits in
            let value = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: value.0, green: value.1, blue: value.2, alpha: 1)
        })
    }

    private let base = dynamic(light: (0.91, 0.94, 0.98), dark: (0.06, 0.08, 0.13))
    private let topCircle = dynamic(light: (0.95, 0.97, 0.99), dark: (0.09, 0.12, 0.19))
    private let bottomCircle = dynamic(light: (0.88, 0.91, 0.96), dark: (0.08, 0.10, 0.17))

    /// The fill of the white bubble, which turns dark gray in dark mode.
    static let bubbleWhite = dynamic(light: (1, 1, 1), dark: (0.15, 0.17, 0.23))

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            ZStack {
                base
                Circle()
                    .fill(topCircle)
                    .frame(width: width * 1.1)
                    .position(x: width * 0.66, y: height * 0.14)
                Circle()
                    .fill(bottomCircle)
                    .frame(width: width * 1.2)
                    .position(x: width * 0.66, y: height * 0.94)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Bubble shape and button

/// A rounded chat bubble with a small tail under one of its bottom corners.
private struct BubbleShape: Shape {
    enum Tail { case bottomRight, bottomLeft }

    /// How far the tail reaches below the bubble. Content needs this much extra room at the bottom.
    static let tailHeight: CGFloat = 18

    let tail: Tail

    func path(in rect: CGRect) -> Path {
        let body = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height - Self.tailHeight)
        var path = Path(roundedRect: body, cornerRadius: 34, style: .continuous)

        let tailWidth: CGFloat = 26
        let inset: CGFloat = 36
        let outerX = tail == .bottomRight ? body.maxX - inset : body.minX + inset
        let innerX = tail == .bottomRight ? outerX - tailWidth : outerX + tailWidth

        // The outer side drops straight down; the inner side curves back up into the bubble.
        var flag = Path()
        flag.move(to: CGPoint(x: outerX, y: body.maxY - 2))
        flag.addLine(to: CGPoint(x: outerX, y: body.maxY + Self.tailHeight))
        flag.addQuadCurve(
            to: CGPoint(x: innerX, y: body.maxY - 2),
            control: CGPoint(x: innerX + (outerX - innerX) * 0.35, y: body.maxY + Self.tailHeight * 0.4)
        )
        flag.closeSubpath()
        path.addPath(flag)
        return path
    }
}

private struct BubbleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Illustration

/// A small phone with a chat on each half, for the two-people-one-phone card.
private struct PhoneIllustration: View {
    private let outline = Color(red: 0.18, green: 0.31, blue: 0.52)
    private let blue = Color(red: 0.27, green: 0.44, blue: 0.72)
    private let softBlue = Color(red: 0.80, green: 0.87, blue: 0.95)

    var body: some View {
        VStack(spacing: 0) {
            half(tinted: true)
            Rectangle().fill(outline).frame(height: 2)
            half(tinted: false)
        }
        .frame(width: 62, height: 96)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(outline, lineWidth: 3.5))
        .accessibilityHidden(true)
    }

    private func half(tinted: Bool) -> some View {
        ZStack {
            tinted ? softBlue : Color.white
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(blue).frame(width: tinted ? 32 : 24, height: 9)
                Capsule()
                    .fill(tinted ? Color.white : softBlue)
                    .frame(width: 22, height: 8)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal, 7)
        }
        .overlay(alignment: tinted ? .top : .bottom) {
            Capsule().fill(outline).frame(width: 12, height: 3).padding(.vertical, 4)
        }
    }
}

struct SettingsPlaceholderView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "gearshape")
                .font(.system(size: 40))
                .foregroundStyle(Color("AZURE"))

            Text("الإعدادات")
                .font(.title2.bold())

            Text("هذه الصفحة مخصصة لشاشة الإعدادات، ويمكن للفريق استبدال محتواها لاحقاً.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground).opacity(0.25))
        .navigationTitle("الإعدادات")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("HomeView - Light / RTL") {
    HomeView()
        .modelContainer(for: HomeSession.self, inMemory: true)
}

#Preview("HomeView - 100% Scale") {
    HomeView()
        .modelContainer(for: HomeSession.self, inMemory: true)
        .environment(\.dynamicTypeSize, .large)
}
