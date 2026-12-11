import SwiftUI
import WidgetKit

/// Nothing changes in Scan: one entry, never reloaded.
struct StillProvider: TimelineProvider {
  struct Entry: TimelineEntry {
    let date = Date()
  }

  func placeholder(in context: Context) -> Entry { Entry() }

  func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
    completion(Entry())
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
    completion(Timeline(entries: [Entry()], policy: .never))
  }
}

/// Scan: the small one opens the camera; the medium one adds photos, the
/// clipboard, Create and History; on the Lock Screen a round button, a
/// rectangle and a line by the date.
struct ScanWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShelf.scanKind, provider: StillProvider()) { _ in
      ScanView()
    }
    .configurationDisplayName("Scan")
    .description("Opens the camera to scan a code.")
    .supportedFamilies([
      .systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline,
    ])
  }
}

struct ScanView: View {
  @Environment(\.widgetFamily) private var family

  var body: some View {
    switch family {
    case .accessoryCircular:
      ZStack {
        AccessoryWidgetBackground()
        Image(systemName: "qrcode.viewfinder").font(.title2.weight(.semibold))
      }
      .widgetURL(EntryLink.scan)
      .accessibilityLabel(Text("Scan a code"))
      .containerBackground(.clear, for: .widget)
    case .accessoryRectangular:
      HStack(spacing: 10) {
        Image(systemName: "qrcode.viewfinder").font(.title2.weight(.semibold))
        VStack(alignment: .leading, spacing: 0) {
          Text("Scan").font(.headline).widgetAccentable()
          Text("Opens the camera").font(.caption)
        }
        Spacer(minLength: 0)
      }
      .widgetURL(EntryLink.scan)
      .containerBackground(.clear, for: .widget)
    case .accessoryInline:
      Label("Scan a code", systemImage: "qrcode.viewfinder")
        .widgetURL(EntryLink.scan)
        .containerBackground(.clear, for: .widget)
    case .systemMedium:
      medium
    default:
      small
    }
  }

  private var small: some View {
    VStack(alignment: .leading) {
      ScanBadge(size: 48)
      Spacer(minLength: 0)
      Text("Scan")
        .font(.system(size: 22, weight: .semibold))
        .foregroundStyle(Palette.nightInk)
      Text("Opens the camera")
        .font(.system(size: 12, weight: .medium))
        .foregroundStyle(Palette.nightInk.opacity(0.6))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .widgetURL(EntryLink.scan)
    .containerBackground(Palette.night, for: .widget)
  }

  private var medium: some View {
    HStack(spacing: 8) {
      Link(destination: EntryLink.scan) {
        VStack(spacing: 6) {
          Image(systemName: "qrcode.viewfinder").font(.system(size: 28, weight: .semibold))
          Text("Scan").font(.system(size: 15, weight: .semibold))
        }
        .foregroundStyle(Palette.onMint)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.mint, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      }
      .frame(width: 124)
      Grid(horizontalSpacing: 8, verticalSpacing: 8) {
        GridRow {
          ScanButton(title: "Photos", symbol: "photo.on.rectangle", link: EntryLink.photos)
          ScanButton(title: "Paste", symbol: "doc.on.clipboard", link: EntryLink.paste)
        }
        GridRow {
          ScanButton(title: "History", symbol: "clock.arrow.circlepath", link: EntryLink.history())
          ScanButton(title: "Create", symbol: "plus.square", link: EntryLink.create)
        }
      }
    }
    .containerBackground(Palette.night, for: .widget)
  }
}

/// The round mint mark of Scan.
struct ScanBadge: View {
  let size: CGFloat

  var body: some View {
    Image(systemName: "qrcode.viewfinder")
      .font(.system(size: size * 0.45, weight: .semibold))
      .foregroundStyle(Palette.onMint)
      .frame(width: size, height: size)
      .background(Palette.mint, in: Circle())
      .widgetAccentable()
  }
}

/// One of the medium Scan's smaller buttons.
struct ScanButton: View {
  let title: LocalizedStringKey
  let symbol: String
  let link: URL

  var body: some View {
    Link(destination: link) {
      VStack(spacing: 4) {
        Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
        Text(title).font(.system(size: 12, weight: .semibold)).lineLimit(1)
          .minimumScaleFactor(0.8)
      }
      .foregroundStyle(Palette.nightInk)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(
        Color.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
  }
}
