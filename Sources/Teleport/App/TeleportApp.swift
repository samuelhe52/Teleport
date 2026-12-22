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

struct TeleportSettingsView: View {
    @AppStorage(AppleMapsSourceSetting.defaultsKey)
    private var mapsSource: AppleMapsSourceSetting = .automatic
    @AppStorage(AppleMapsSource.detectedKey) private var detectedMapsSource: AppleMapsSource?

    private var automaticLabel: LocalizedStringResource {
        switch detectedMapsSource {
        case .china: TeleportStrings.mapsSourceAutomaticChina
        case .international: TeleportStrings.mapsSourceAutomaticInternational
        case nil: TeleportStrings.mapsSourceAutomatic
        }
    }

    var body: some View {
        Form {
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
}
