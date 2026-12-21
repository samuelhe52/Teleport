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
                await viewModel.refreshDevices()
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
    @AppStorage(CoordinateTransformMode.defaultsKey)
    private var coordinateTransformMode: CoordinateTransformMode = .automatic

    var body: some View {
        Form {
            Picker(selection: $coordinateTransformMode) {
                Text(TeleportStrings.coordinateTransformAutomatic)
                    .tag(CoordinateTransformMode.automatic)
                Text(TeleportStrings.coordinateTransformAlways)
                    .tag(CoordinateTransformMode.always)
                Text(TeleportStrings.coordinateTransformNever)
                    .tag(CoordinateTransformMode.never)
            } label: {
                Text(TeleportStrings.coordinateTransformTitle)
            }
            .pickerStyle(.radioGroup)

            Text(TeleportStrings.coordinateTransformFootnote)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(width: 520)
    }
}
