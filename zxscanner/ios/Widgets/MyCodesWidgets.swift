import SwiftUI
import WidgetKit

/// The shelf the app left, read when the widgets ask; reloaded by the app
/// whenever My codes change (WidgetsChannel).
struct ShelfProvider: TimelineProvider {
  struct Entry: TimelineEntry {
    let date = Date()
    /// `nil` without the App Group, while History is locked, or before the
    /// app has run.
    let shelf: WidgetShelf?
  }

  func placeholder(in context: Context) -> Entry { Entry(shelf: nil) }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(Entry(shelf: WidgetShelf.read()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [Entry(shelf: WidgetShelf.read())], policy: .never))
  }
}

/// My code: the first of My codes, drawn to be scanned from the Home
/// Screen; on the Lock Screen only its name, as codes are never shown there.
struct MyCodeWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShelf.favouriteKind, provider: ShelfProvider()) { entry in
      MyCodeView(code: entry.shelf?.favourite)
    }
    .configurationDisplayName("My code")
    .description("The first of My codes, ready to be scanned.")
    .supportedFamilies([.systemSmall, .accessoryRectangular])
  }
}

/// My codes: two of them side by side; a tap opens one full screen.
struct MyCodesWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShelf.mineKind, provider: ShelfProvider()) { entry in
      MyCodesView(codes: Array((entry.shelf?.mine ?? []).prefix(2)))
    }
    .configurationDisplayName("My codes")
    .description("Two of My codes, ready to be scanned.")
    .supportedFamilies([.systemMedium])
  }
}

struct MyCodeView: View {
  let code: WidgetShelf.Code?
  @Environment(\.widgetFamily) private var family

  var body: some View {
    if family == .accessoryRectangular {
      lockScreen
    } else if let code {
      CodeTile(code: code)
        .widgetURL(EntryLink.mine(id: code.id))
        .containerBackground(Palette.paper, for: .widget)
    } else {
      EmptyShelf()
        .widgetURL(EntryLink.mine)
        .containerBackground(Palette.paper, for: .widget)
    }
  }

  private var lockScreen: some View {
    HStack(spacing: 10) {
      Image(systemName: code.map { symbol(ofKind: $0.kind) } ?? "qrcode")
        .font(.title2.weight(.semibold))
      VStack(alignment: .leading, spacing: 0) {
        Group {
          if let code {
            Text(verbatim: code.title)
          } else {
            Text("My codes")
          }
        }
        .font(.headline).lineLimit(1).widgetAccentable()
        Text("Tap to show the code").font(.caption).lineLimit(1)
      }
      Spacer(minLength: 0)
    }
    .widgetURL(code.map { EntryLink.mine(id: $0.id) } ?? EntryLink.mine)
    .containerBackground(.clear, for: .widget)
  }
}

struct MyCodesView: View {
  let codes: [WidgetShelf.Code]

  var body: some View {
    Group {
      if codes.isEmpty {
        EmptyShelf().widgetURL(EntryLink.mine)
      } else {
        HStack(spacing: 18) {
          ForEach(codes, id: \.id) { code in
            Link(destination: EntryLink.mine(id: code.id)) {
              CodeTile(code: code)
            }
          }
        }
      }
    }
    .containerBackground(Palette.paper, for: .widget)
  }
}

/// A code as the app drew it, with its name under it.
struct CodeTile: View {
  let code: WidgetShelf.Code

  var body: some View {
    VStack(spacing: 6) {
      if let data = WidgetShelf.picture(of: code), let image = UIImage(data: data) {
        codeImage(image)
      } else {
        Image(systemName: symbol(ofKind: code.kind))
          .font(.system(size: 40, weight: .semibold))
          .foregroundStyle(Palette.inkMuted)
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
      Text(verbatim: code.title)
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(Palette.ink)
        .lineLimit(1)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: code.title))
    .accessibilityHint(Text("Opens the code full screen"))
  }

  @ViewBuilder
  private func codeImage(_ image: UIImage) -> some View {
    // Tinted and clear Home Screens would recolour the code: kept as drawn.
    if #available(iOS 18.0, *) {
      Image(uiImage: image).resizable().interpolation(.none)
        .widgetAccentedRenderingMode(.fullColor).scaledToFit()
    } else {
      Image(uiImage: image).resizable().interpolation(.none).scaledToFit()
    }
  }
}

/// No codes to show: without the App Group, while History is locked, or
/// before any of My codes. A tap opens My codes.
struct EmptyShelf: View {
  var body: some View {
    VStack(spacing: 8) {
      Image(systemName: "qrcode")
        .font(.system(size: 34, weight: .semibold))
        .foregroundStyle(Palette.lockInk)
      Text("My codes")
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(Palette.ink)
      Text("Open My codes")
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(Palette.inkMuted)
    }
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
