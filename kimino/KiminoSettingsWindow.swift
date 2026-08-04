import AppKit
import FlowingDaySettings
import SwiftUI

struct ClockDraft: Identifiable {
  let id: UUID
  var timezone: String
  var color: Color

  init(id: UUID = UUID(), timezone: String, color: Color) {
    self.id = id
    self.timezone = timezone
    self.color = color
  }

  init(clock: Clock) {
    self.init(timezone: clock.timezone, color: Color(nsColor: clock.color))
  }

  func makeClock() -> Clock {
    Clock(timezone: timezone, color: NSColor(color))!
  }
}

@MainActor
final class KiminoSettingsModel: ObservableObject {
  @Published var clocks: [ClockDraft] = []
  @Published var selectedClockID: ClockDraft.ID?

  func reload(from clocks: [Clock]) {
    self.clocks = clocks.map(ClockDraft.init)
    selectedClockID = self.clocks.first?.id
  }

  func addClock() {
    let clock = ClockDraft(
      timezone: "Europe/London",
      color: Color(red: 0.946, green: 0.829, blue: 0.243)
    )
    clocks.append(clock)
    selectedClockID = clock.id
  }

  func removeSelectedClock() {
    guard clocks.count > 1, let selectedClockID,
      let index = clocks.firstIndex(where: { $0.id == selectedClockID })
    else { return }

    clocks.remove(at: index)
    self.selectedClockID = clocks[min(index, clocks.count - 1)].id
  }

  var savedClocks: [Clock] {
    clocks.map { $0.makeClock() }
  }
}

@MainActor
final class KiminoSettingsWindowController {
  private let model: KiminoSettingsModel
  private let presenter: SettingsWindowPresenter<KiminoSettingsView>

  init(onSave: @escaping @MainActor ([Clock]) -> Void) {
    let model = KiminoSettingsModel()
    self.model = model
    presenter = SettingsWindowPresenter(
      configuration: SettingsWindowConfiguration(
        size: CGSize(width: 880, height: 620),
        minimumSize: CGSize(width: 800, height: 560)
      ),
      rootView: KiminoSettingsView(model: model, onSave: onSave),
      onShow: {
        model.reload(from: AppDelegate.loadClocks())
      }
    )
  }

  func show() {
    presenter.show()
  }
}

private enum KiminoSettingsPage: Hashable {
  case general
  case clocks
  case about
}

enum KiminoSettingsAppearance: String {
  case system
  case light
  case dark

  static let `default`: Self = .dark

  var colorScheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

struct KiminoSettingsView: View {
  @Environment(\.settingsWindowActions) private var windowActions
  @ObservedObject var model: KiminoSettingsModel
  @State private var selection = KiminoSettingsPage.general
  @AppStorage("settingsAppearance") private var appearance = KiminoSettingsAppearance.default
  let onSave: @MainActor ([Clock]) -> Void

  private let timezones = TimeZone.knownTimeZoneIdentifiers.map {
    SettingsPopupOption($0, label: $0)
  }

  var body: some View {
    SettingsView(
      selection: $selection,
      configuration: SettingsViewConfiguration(
        applicationName: "Kimino",
        settingsTitle: "Settings",
        applicationIcon: NSApp.applicationIconImage,
        defaultAccent: kiminoAccent
      ),
      groups: [
        SettingsPageGroup(
          id: "primary",
          pages: [
            SettingsPage(
              id: KiminoSettingsPage.general,
              title: "General",
              subtitle: "Settings window appearance",
              icon: .system("gearshape")
            ) {
              generalPane
            },
            SettingsPage(
              id: KiminoSettingsPage.clocks,
              title: "Clocks",
              subtitle: "Time zones and display colors",
              icon: .system("clock")
            ) {
              clocksPane
            },
            SettingsPage(
              id: KiminoSettingsPage.about,
              title: "About",
              subtitle: "Version, credits, and licenses",
              icon: .application
            ) {
              KiminoAboutPane(versionText: Self.versionText)
            },
          ]
        )
      ]
    )
    .preferredColorScheme(appearance.colorScheme)
  }

  private var kiminoAccent: SettingsAccent {
    SettingsAccent(
      fill: SettingsPalette.dynamic(light: 0x1394F6, dark: 0x5BB5F7),
      foreground: SettingsPalette.dynamic(light: 0x0871BD, dark: 0x82CAFF)
    )
  }

  private var selectedClockIndex: Int? {
    guard let selectedClockID = model.selectedClockID else { return nil }
    return model.clocks.firstIndex { $0.id == selectedClockID }
  }

  private static var versionText: String {
    let info = Bundle.main.infoDictionary
    let version = info?["CFBundleShortVersionString"] as? String ?? "2.0.0"
    let build = info?["CFBundleVersion"] as? String ?? "1"
    return "Version \(version) (\(build))"
  }

  private var generalPane: some View {
    SettingsPaneStack {
      SettingsSection("Appearance") {
        SettingsSegmentedRow(
          symbol: "circle.lefthalf.filled",
          title: "Color Scheme",
          caption: "Choose how the settings window looks.",
          controlWidth: 280,
          selection: $appearance,
          options: [
            SettingsPopupOption(.system, label: "System"),
            SettingsPopupOption(.light, label: "Light"),
            SettingsPopupOption(.dark, label: "Dark"),
          ]
        )
      }
    }
  }

  private var clocksPane: some View {
    SettingsPaneStack {
      SettingsSection(
        "Clocks",
        footer: "Select a clock to change its time zone and display color."
      ) {
        ClockList(model: model)
      }

      if let selectedClockIndex {
        SettingsSection("Selected Clock") {
          SettingsSearchPickerRow(
            symbol: "globe",
            title: "Time Zone",
            caption: "Search by region or city.",
            maximumVisibleOptions: 7,
            selection: $model.clocks[selectedClockIndex].timezone,
            options: timezones
          )
          SettingsRowSeparator()
          SettingsColorPickerRow(
            symbol: "paintpalette",
            title: "Text Color",
            caption: "Used for the clock digits.",
            selection: $model.clocks[selectedClockIndex].color
          )
          SettingsRowSeparator()
          SettingsRow(symbol: "eye", title: "Preview") {
            Text("12:34")
              .font(.system(size: 22, weight: .medium, design: .monospaced))
              .foregroundStyle(model.clocks[selectedClockIndex].color)
              .padding(.horizontal, 14)
              .padding(.vertical, 7)
              .background(Color.black.opacity(0.92), in: RoundedRectangle(cornerRadius: 8))
          }
        }
      }

      HStack(spacing: 9) {
        Spacer()
        Button("Cancel") {
          windowActions.dismiss()
        }
        .buttonStyle(SettingsSoftButtonStyle())

        Button("Save Changes") {
          onSave(model.savedClocks)
          windowActions.dismiss()
        }
        .buttonStyle(SettingsSoftButtonStyle(isProminent: true))
      }
    }
  }
}

private struct KiminoAboutPane: View {
  @Environment(\.settingsTypography) private var typography
  let versionText: String

  var body: some View {
    SettingsPaneStack {
      VStack(alignment: .leading, spacing: 4) {
        Text("Kimino")
          .font(typography.contentTitle.font)
          .foregroundStyle(SettingsPalette.ink)
        Text(versionText)
          .font(typography.pageSubtitle.font)
          .foregroundStyle(SettingsPalette.faint)
        Text("A compact collection of clocks for the time zones you care about.")
          .font(typography.body.font)
          .foregroundStyle(SettingsPalette.muted)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.top, 4)
      }

      SettingsSection("Acknowledgements") {
        SettingsLinkRow(
          symbol: "slider.horizontal.3",
          title: "FlowingDayUI",
          caption: "Reusable settings interface · Apache 2.0",
          buttonTitle: "GitHub",
          destination: Self.flowingDayUIURL,
          help: "Open FlowingDayUI on GitHub"
        )
        SettingsRowSeparator(isIndented: true)
        SettingsLinkRow(
          symbol: "textformat.123",
          title: "LEDTextLabel",
          caption: "LED clock text rendering · Apache 2.0",
          buttonTitle: "GitHub",
          destination: Self.ledTextLabelURL,
          help: "Open LEDTextLabel on GitHub"
        )
      }

      Text("Copyright © 2019–2026 Cocoa")
        .font(typography.pageSubtitle.font)
        .foregroundStyle(SettingsPalette.faint)
        .padding(.leading, 4)
    }
  }

  private static let flowingDayUIURL = URL(
    string: "https://github.com/cocoa-xu/flowing-day-ui"
  )!
  private static let ledTextLabelURL = URL(
    string: "https://github.com/cocoa-xu/LEDTextLabel"
  )!
}

private struct ClockList: View {
  @ObservedObject var model: KiminoSettingsModel

  var body: some View {
    VStack(spacing: 0) {
      ForEach(Array(model.clocks.enumerated()), id: \.element.id) { index, clock in
        if index > 0 {
          SettingsRowSeparator()
        }
        ClockListRow(
          clock: clock,
          isSelected: clock.id == model.selectedClockID
        ) {
          model.selectedClockID = clock.id
        }
      }

      SettingsRowSeparator()
      HStack(spacing: 8) {
        Button {
          model.addClock()
        } label: {
          Label("Add Clock", systemImage: "plus")
        }
        .buttonStyle(SettingsSoftButtonStyle())

        Button {
          model.removeSelectedClock()
        } label: {
          Label("Remove", systemImage: "minus")
        }
        .buttonStyle(SettingsSoftButtonStyle())
        .disabled(model.clocks.count <= 1)

        Spacer()
      }
      .padding(.horizontal, 18)
      .padding(.vertical, 10)
    }
  }
}

private struct ClockListRow: View {
  @Environment(\.settingsAccent) private var accent
  @Environment(\.settingsTypography) private var typography
  let clock: ClockDraft
  let isSelected: Bool
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      HStack(spacing: 12) {
        Circle()
          .fill(clock.color)
          .frame(width: 18, height: 18)
          .overlay {
            Circle().strokeBorder(SettingsPalette.edge)
          }
        Text(clock.timezone)
          .font(typography.rowTitle.font)
          .foregroundStyle(isSelected ? accent.foreground : SettingsPalette.ink)
          .lineLimit(1)
        Spacer()
        if isSelected {
          Image(systemName: "checkmark")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(accent.foreground)
        }
      }
      .padding(.horizontal, 18)
      .frame(minHeight: 44)
      .background(isSelected ? accent.wash : Color.clear)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }
}
