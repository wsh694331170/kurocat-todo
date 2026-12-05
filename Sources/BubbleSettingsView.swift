import AppKit
import SwiftUI

struct BubbleSettingsView: View {
    @ObservedObject var settings: BubbleSettings
    let presenter: ReminderPresenter
    let close: () -> Void

    private let colors: [(String, String)] = [
        ("墨夜", "#262238"), ("深海", "#173B5C"), ("森林", "#245447"),
        ("樱粉", "#7D3F59"), ("暖橘", "#794B25"), ("奶油", "#F1E6D2")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(systemName: "paintpalette.fill").font(.system(size: 27)).foregroundStyle(.indigo)
                    .frame(width: 48, height: 48).background(Color.indigo.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 4) {
                    Text("提醒气泡样式").font(.system(size: 19, weight: .bold))
                    Text("独立显示，不占用桌宠歌词气泡").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("背景颜色")
                HStack(spacing: 9) {
                    ForEach(colors, id: \.1) { name, hex in
                        Button { settings.backgroundHex = hex } label: {
                            Circle().fill(settings.color(hex)).frame(width: 32, height: 32)
                                .overlay(Circle().strokeBorder(Color.primary.opacity(0.13)))
                                .overlay {
                                    if settings.backgroundHex.caseInsensitiveCompare(hex) == .orderedSame {
                                        Image(systemName: "checkmark").font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(hex == "#F1E6D2" ? Color.black : Color.white)
                                    }
                                }
                        }.buttonStyle(.plain).help(name)
                    }
                    ColorPicker("自选", selection: colorBinding(for: \.backgroundHex), supportsOpacity: false)
                        .labelsHidden().frame(width: 34)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("文字颜色")
                HStack(spacing: 9) {
                    ForEach([("白色", "#FFFFFF"), ("奶油", "#F1E6D2"), ("浅蓝", "#CBE8FF"), ("浅粉", "#FFD6E3"), ("黑色", "#1C1C1E")], id: \.1) { name, hex in
                        Button { settings.textHex = hex } label: {
                            Circle().fill(settings.color(hex)).frame(width: 29, height: 29)
                                .overlay(Circle().strokeBorder(Color.primary.opacity(0.18)))
                                .overlay {
                                    if settings.textHex.caseInsensitiveCompare(hex) == .orderedSame {
                                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(hex == "#1C1C1E" ? Color.white : Color.black)
                                    }
                                }
                        }.buttonStyle(.plain).help(name)
                    }
                    ColorPicker("自选", selection: colorBinding(for: \.textHex), supportsOpacity: false)
                        .labelsHidden().frame(width: 34)
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                HStack { sectionTitle("文字大小"); Spacer(); Text("\(Int(settings.fontSize)) pt").font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary) }
                Slider(value: $settings.fontSize, in: 12...24, step: 1)
                    .tint(.indigo)
                HStack { Text("较小"); Spacer(); Text("较大") }.font(.system(size: 10)).foregroundStyle(.tertiary)
            }

            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    sectionTitle("显示时长")
                    Spacer()
                    Text(durationLabel).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                }
                Slider(value: $settings.duration, in: 2...300, step: 1).tint(.indigo)
                HStack { Text("2 秒"); Spacer(); Text("5 分钟") }.font(.system(size: 10)).foregroundStyle(.tertiary)
            }

            Toggle(isOn: $settings.soundEnabled) {
                Label("提醒时播放提示音", systemImage: "speaker.wave.2")
                    .font(.system(size: 12, weight: .medium))
            }.toggleStyle(.switch).tint(.indigo)

            VStack(alignment: .leading, spacing: 9) {
                sectionTitle("桌宠周围的位置")
                Picker("位置", selection: $settings.position) {
                    ForEach(BubblePosition.allCases) { position in Text(position.title).tag(position) }
                }
                .pickerStyle(.segmented).labelsHidden()
            }

            HStack(spacing: 12) {
                preview
                Spacer()
                Button { presenter.show("记得休息一下", preview: true) } label: {
                    Label("桌面预览", systemImage: "eye").font(.system(size: 12, weight: .semibold))
                }.buttonStyle(.borderedProminent).tint(.indigo)
            }

            Text("提醒气泡不会打断歌词；重叠时会暂时显示在歌词上层。")
                .font(.system(size: 10)).foregroundStyle(.tertiary)


            HStack { Spacer(); Button("完成", action: close).keyboardShortcut(.defaultAction) }
        }
        .padding(24).frame(width: 450, height: 660)
        .environment(\.locale, Locale(identifier: "zh_CN"))
    }

    private var durationLabel: String {
        let seconds = Int(settings.duration)
        return seconds < 60 ? "\(seconds) 秒" : "\(seconds / 60) 分 \(seconds % 60) 秒"
    }

    private var preview: some View {
        SpeechBubble(text: "记得休息一下", fill: settings.color(settings.backgroundHex),
                     ink: settings.color(settings.textHex), size: settings.fontSize,
                     position: settings.position)
            .frame(width: 240, height: 62)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 12, weight: .semibold))
    }

    private func colorBinding(for keyPath: ReferenceWritableKeyPath<BubbleSettings, String>) -> Binding<Color> {
        Binding(get: { settings.color(settings[keyPath: keyPath]) }, set: { color in
            guard let components = NSColor(color).usingColorSpace(.deviceRGB) else { return }
            settings[keyPath: keyPath] = String(format: "#%02X%02X%02X", Int(components.redComponent * 255), Int(components.greenComponent * 255), Int(components.blueComponent * 255))
        })
    }
}
