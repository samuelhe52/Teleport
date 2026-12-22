import AppKit
import SwiftUI

final class AppLifecycleDelegate: NSObject, NSApplicationDelegate {
    var shutdownHandler: (() async -> Void)?

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let shutdownHandler else {
            return .terminateNow
        }

        Task {
            await shutdownHandler()
            NSApp.reply(toApplicationShouldTerminate: true)
        }

        return .terminateLater
    }
}

@main
struct TeleportApp: App {
    @NSApplicationDelegateAdaptor(AppLifecycleDelegate.self) private var appDelegate
    @State private var viewModel = AppViewModel(
        registry: DeviceRegistry(
            services: [
                SimulatorLocationService(),
                USBDeviceLocationService()
            ]
        )
    )

    var body: some Scene {
        WindowGroup {
            NavigationSplitView {
                DeviceSidebarView(viewModel: viewModel)
            } content: {
                MapWorkspaceView(viewModel: viewModel)
            } detail: {
                InspectorPanelView(viewModel: viewModel)
                    .navigationSplitViewColumnWidth(min: 260, ideal: 280, max: 340)
            }
            .task {
                appDelegate.shutdownHandler = {
                    await viewModel.prepareForTermination()
                }
                async let mapsSourceDetection: Void = AppleMapsSource.detect()
                await viewModel.refreshDevices()
                await mapsSourceDetection
            }
            .frame(minWidth: 1200, minHeight: 720)
        }
        .windowResizability(.contentSize)

        Settings {
            TeleportSettingsView()
        }
    }
}

/// The language Teleport's interface uses, independent of the system language.
/// Stored as the app's own `AppleLanguages` preference, which macOS reads at launch.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"

    private static let appleLanguagesKey = "AppleLanguages"

    var id: String { rawValue }

    /// Each language is listed in its own script so it can be found whatever the current language.
    var nativeName: String? {
        switch self {
        case .system: nil
        case .english: "English"
        case .simplifiedChinese: "简体中文"
        case .traditionalChinese: "繁體中文"
        }
    }

    /// Reads only Teleport's own setting, not the system-wide language list.
    static var current: AppLanguage {
        let appDomain = Bundle.main.bundleIdentifier.flatMap {
            UserDefaults.standard.persistentDomain(forName: $0)
        }
        guard let languages = appDomain?[appleLanguagesKey] as? [String],
            let first = languages.first,
            let language = AppLanguage(rawValue: first)
        else {
            return .system
        }
        return language
    }

    func apply() {
        if self == .system {
            UserDefaults.standard.removeObject(forKey: Self.appleLanguagesKey)
        } else {
            UserDefaults.standard.set([rawValue], forKey: Self.appleLanguagesKey)
        }
    }
}

struct TeleportSettingsView: View {
    @AppStorage(AppleMapsSourceSetting.defaultsKey)
    private var mapsSource: AppleMapsSourceSetting = .automatic
    @AppStorage(AppleMapsSource.detectedKey) private var detectedMapsSource: AppleMapsSource?
    @State private var language = AppLanguage.current
    @State private var launchLanguage = AppLanguage.current

    private var automaticLabel: LocalizedStringResource {
        switch detectedMapsSource {
        case .china: TeleportStrings.mapsSourceAutomaticChina
        case .international: TeleportStrings.mapsSourceAutomaticInternational
        case nil: TeleportStrings.mapsSourceAutomatic
        }
    }

    var body: some View {
        Form {
            Picker(selection: $language) {
                ForEach(AppLanguage.allCases) { option in
                    if let nativeName = option.nativeName {
                        Text(verbatim: nativeName).tag(option)
                    } else {
                        Text(TeleportStrings.languageSystemDefault).tag(option)
                    }
                }
            } label: {
                Text(TeleportStrings.languageTitle)
            }
            .pickerStyle(.menu)
            .onChange(of: language) { _, newValue in
                newValue.apply()
            }

            if language != launchLanguage {
                HStack {
                    Text(TeleportStrings.languageRestartHint)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button(String(localized: TeleportStrings.languageRestartNow)) {
                        Self.relaunch()
                    }
                }
            }

            Divider()

            Picker(selection: $mapsSource) {
                Text(automaticLabel)
                    .tag(AppleMapsSourceSetting.automatic)
                Text(TeleportStrings.mapsSourceChina)
                    .tag(AppleMapsSourceSetting.china)
                Text(TeleportStrings.mapsSourceInternational)
                    .tag(AppleMapsSourceSetting.international)
            } label: {
                Text(TeleportStrings.mapsSourceTitle)
            }
            .pickerStyle(.radioGroup)

            Text(TeleportStrings.mapsSourceFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 520)
    }

    /// Quits through the normal shutdown path, which stops any simulation and disconnects devices,
    /// and opens Teleport again only once this process has exited.
    private static func relaunch() {
        let waitThenOpen = Process()
        waitThenOpen.executableURL = URL(fileURLWithPath: "/bin/sh")
        waitThenOpen.arguments = [
            "-c",
            "while kill -0 \"$1\" 2>/dev/null; do sleep 0.2; done; /usr/bin/open \"$0\"",
            Bundle.main.bundlePath,
            String(ProcessInfo.processInfo.processIdentifier),
        ]
        do {
            try waitThenOpen.run()
        } catch {
            return
        }
        NSApp.terminate(nil)
    }
}
