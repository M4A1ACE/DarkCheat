import SwiftUI
import UIKit

// MARK: - App entry

@main
struct LauncherApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

enum Stage { case loading, key, launching }

struct RootView: View {
    @State private var stage: Stage = .loading

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.05, blue: 0.12),
                         Color(red: 0.14, green: 0.05, blue: 0.28)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ).ignoresSafeArea()

            switch stage {
            case .loading:
                LoadingView {
                    withAnimation { stage = KeyStore.hasSavedKey ? .launching : .key }
                }
            case .key:
                KeyView { withAnimation { stage = .launching } }
            case .launching:
                LaunchView()
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Loading screen

struct LoadingView: View {
    var onFinish: () -> Void
    @State private var progress: CGFloat = 0
    @State private var spin = false
    @State private var pulse = false

    var body: some View {
        VStack(spacing: 36) {
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(
                        AngularGradient(colors: [.purple, .cyan], center: .center),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(spin ? 360 : 0))
                    .animation(.linear(duration: 1.1).repeatForever(autoreverses: false), value: spin)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
                    .scaleEffect(pulse ? 1.12 : 0.92)
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
            }
            .frame(width: 110, height: 110)

            VStack(spacing: 12) {
                Text("Loading…")
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.1))
                    Capsule()
                        .fill(LinearGradient(colors: [.purple, .cyan], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 240 * progress)
                }
                .frame(width: 240, height: 8)
                Text("\(Int(progress * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .onAppear {
            spin = true
            pulse = true
            withAnimation(.easeInOut(duration: 2.6)) { progress = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { onFinish() }
        }
    }
}

// MARK: - Key system

enum KeyStore {
    // DEMO MODE: keys are checked offline against this list.
    // Anyone who unpacks the app can read this list, so don't use it for real licensing.
    static let demoKeys: Set<String> = [
        "DEMO-1A2B-3C4D",
        "DEMO-5E6F-7A8B",
        "DEMO-9C0D-1E2F",
        "DEMO-3A4B-5C6D",
        "DEMO-7E8F-9A0B",
        "DEMO-FREE-2026",
        "DEMO-TEST-0001",
        "DEMO-TEST-0002"
    ]
    private static let saveKey = "saved_license_key"

    static var hasSavedKey: Bool {
        guard let k = UserDefaults.standard.string(forKey: saveKey) else { return false }
        return demoKeys.contains(k)
    }

    static func validate(_ key: String) async -> Result<Void, Error> {
        try? await Task.sleep(nanoseconds: 900_000_000) // fake "checking" delay
        let k = key.uppercased()
        guard demoKeys.contains(k) else { return .failure(KeyError.invalid) }
        UserDefaults.standard.set(k, forKey: saveKey)
        return .success(())
    }

    enum KeyError: LocalizedError {
        case invalid
        var errorDescription: String? { "Invalid key." }
    }
}

struct KeyView: View {
    var onSuccess: () -> Void
    @State private var key = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 22) {
            Image(systemName: "key.fill")
                .font(.system(size: 40))
                .foregroundStyle(LinearGradient(colors: [.purple, .cyan], startPoint: .top, endPoint: .bottom))
            Text("Enter your key")
                .font(.system(.title2, design: .rounded).weight(.bold))

            TextField("XXXX-XXXX-XXXX", text: $key)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .padding(14)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                .frame(maxWidth: 300)

            if let error { Text(error).font(.footnote).foregroundStyle(.red) }

            Button {
                Task {
                    busy = true; error = nil
                    switch await KeyStore.validate(key.trimmingCharacters(in: .whitespaces)) {
                    case .success: onSuccess()
                    case .failure(let e): error = e.localizedDescription
                    }
                    busy = false
                }
            } label: {
                Group { busy ? AnyView(ProgressView()) : AnyView(Text("Verify")) }
                    .frame(maxWidth: 300).padding(.vertical, 14)
                    .background(LinearGradient(colors: [.purple, .cyan], startPoint: .leading, endPoint: .trailing),
                                in: RoundedRectangle(cornerRadius: 14))
                    .foregroundStyle(.white)
                    .font(.headline)
            }
            .disabled(key.isEmpty || busy)
        }
        .padding()
    }
}

// MARK: - Open the game

struct LaunchView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView().scaleEffect(1.4)
            Text("Opening game…").font(.headline)
        }
        .onAppear {
            // Verify the game's URL scheme on a device that has it installed.
            let game = URL(string: "freefire://")!
            let store = URL(string: "https://apps.apple.com/app/id1300146617")!
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                UIApplication.shared.open(game, options: [:]) { ok in
                    if !ok { UIApplication.shared.open(store) }
                }
            }
        }
    }
}
