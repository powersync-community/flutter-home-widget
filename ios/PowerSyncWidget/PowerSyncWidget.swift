import SwiftUI
import WidgetKit

let widgetGroupId = "group.com.powersync.flutterHomeWidget"

struct NameItem: Identifiable {
    let id: String
    let name: String
}

struct Provider: TimelineProvider {
    private func getDataFromFlutter() -> SimpleEntry {
        let userDefaults = UserDefaults(suiteName: widgetGroupId)
        let listsFromFlutter = userDefaults?.string(forKey: "data_from_flutter") ?? ""
        let nameItems = parseFlutterData(listsFromFlutter)
        return SimpleEntry(date: Date(), nameItems: nameItems)
    }

    private func parseFlutterData(_ data: String) -> [NameItem] {
        guard !data.isEmpty else { return [] }

        return data.components(separatedBy: ",").compactMap { item in
            let parts = item.components(separatedBy: ":")
            if parts.count == 2 {
                let id = parts[0].trimmingCharacters(in: .whitespaces)
                let name = parts[1].trimmingCharacters(in: .whitespaces)
                return NameItem(id: id, name: name)
            }
            return nil
        }
    }

    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(
            date: Date(),
            nameItems: [
                NameItem(id: "1", name: "Sample Name"),
                NameItem(id: "2", name: "Another Name"),
            ])
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> Void) {
        let entry = getDataFromFlutter()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let entry = getDataFromFlutter()
        let timeline = Timeline(entries: [entry], policy: .atEnd)
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let nameItems: [NameItem]
}

struct PowerSyncWidgetEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Lists")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                Spacer()

                // Add button
                Button(
                    intent: BackgroundIntent(
                        url: URL(string: "powerSyncWidget://add"),
                        appGroup: widgetGroupId)
                ) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 10)

            if entry.nameItems.isEmpty {
                // Empty state - takes remaining space
                VStack(spacing: 4) {
                    Image(systemName: "person.3")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    Text("No names yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .frame(minHeight: 60)  // Minimum height for widget
            } else {
                // Names list
                VStack(spacing: 6) {
                    ForEach(entry.nameItems.prefix(5)) { item in
                        HStack(spacing: 8) {
                            Text(item.name)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                                .truncationMode(.tail)

                            Spacer()

                            // Delete button
                            Button(
                                intent: BackgroundIntent(
                                    url: URL(string: "powerSyncWidget://delete/\(item.id)"),
                                    appGroup: widgetGroupId)
                            ) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14))
                                    .foregroundColor(.red.opacity(0.7))
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color(.systemGray6))
                        )
                    }

                    // Show count if there are more items
                    if entry.nameItems.count > 5 {
                        HStack {
                            Spacer()
                            Text("+\(entry.nameItems.count - 5) more")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Spacer()
                        }
                        .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

struct PowerSyncWidget: Widget {
    let kind: String = "PowerSyncWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            if #available(iOS 17.0, *) {
                PowerSyncWidgetEntryView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                PowerSyncWidgetEntryView(entry: entry)
                    .padding()
                    .background()
            }
        }
        .configurationDisplayName("Names Widget")
        .description("Display and manage your list of names.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

#Preview(as: .systemMedium) {
    PowerSyncWidget()
} timeline: {
    SimpleEntry(
        date: .now,
        nameItems: [
            NameItem(id: "1", name: "John Doe"),
            NameItem(id: "2", name: "Jane Smith"),
            NameItem(id: "3", name: "Bob Johnson"),
        ])
    SimpleEntry(date: .now, nameItems: [])
}
