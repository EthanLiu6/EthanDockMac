import AppKit
import SwiftUI

@MainActor
struct SettingsView: View {
    @ObservedObject var controller: PetController

    var body: some View {
        Form {
            Section("外观") {
                Picker("猫咪形象", selection: $controller.skinID) {
                    ForEach(CatSkin.all) { skin in
                        Text(skin.name).tag(skin.id)
                    }
                }
                Picker("键盘主题", selection: $controller.themeID) {
                    ForEach(KeyboardTheme.all) { theme in
                        Text(theme.name).tag(theme.id)
                    }
                }
                HStack {
                    Text("桌宠大小")
                    Slider(value: $controller.scale, in: 0.5...1.0, step: 0.05)
                    Text("\(Int(controller.scale * 100))%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
            }

            Section("行为") {
                Toggle("空闲小动作", isOn: $controller.idleActionsEnabled)
                Toggle("光效粒子", isOn: $controller.particlesEnabled)
                Toggle("暂停输入监听", isOn: $controller.isPaused)
                Toggle("开机自动启动", isOn: Binding(
                    get: { controller.launchAtLogin },
                    set: { controller.setLaunchAtLogin($0) }
                ))
            }

            Section("权限") {
                LabeledContent("辅助功能") {
                    Text(controller.needsAccessibility ? "未授权" : "已授权")
                        .foregroundStyle(controller.needsAccessibility ? .orange : .green)
                }
                LabeledContent("输入监控") {
                    Text(controller.hasInputMonitoring ? "已授权" : "未授权")
                        .foregroundStyle(controller.hasInputMonitoring ? .green : .orange)
                }

                if controller.needsAccessibility || !controller.hasInputMonitoring {
                    Text("全局键盘和鼠标监听需要这两项权限。授权后请重启 EthanDock。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button("打开辅助功能设置") {
                        Permissions.openAccessibilitySettings()
                    }
                    Button("打开输入监控设置") {
                        Permissions.openInputMonitoringSettings()
                    }
                    Button("重新检测") {
                        controller.refreshPermissions()
                    }
                }
            }

            Section("关于") {
                LabeledContent("版本", value: "1.0.0")
                Text("EthanDock for macOS · 原生 Swift / AppKit + SwiftUI")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("退出 EthanDock") {
                    NSApplication.shared.terminate(nil)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 560)
        .padding(.top, 4)
    }
}
