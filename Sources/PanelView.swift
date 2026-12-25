import SwiftUI

struct PanelView: View {
    @ObservedObject var store: Store
    @State private var showsHelpers = false

    private var mainApps: [AppRow] { store.apps.filter { !$0.isHelper } }
    private var helpers: [AppRow] { store.apps.filter(\.isHelper) }

    var body: some View {
        VStack(spacing: 0) {
            header
            if let error = store.error { banner(error) }
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Apps to hide")
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .padding(.horizontal, 8).padding(.bottom, 4)
                    ForEach(mainApps) { row($0) }
                    if !helpers.isEmpty { helperSection }
                }
                .padding(10)
            }
            .frame(height: listHeight)
            Divider()
            settings
        }
        .frame(width: 320)
    }

    private var listHeight: CGFloat {
        let rows = mainApps.count + (showsHelpers ? helpers.count : 0)
        return min(CGFloat(rows) * 36 + (helpers.isEmpty ? 42 : 78), 400)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Mark(size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("Tuckbar").font(.headline)
                Text(status).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button(store.collapsed ? "Show" : "Hide") { store.toggle() }
                .disabled(store.hidden.isEmpty)
        }
        .padding(14)
    }

    private var status: String {
        let count = store.hidden.count
        if count == 0 { return "Pick the apps to tuck away" }
        let apps = count == 1 ? "1 app" : "\(count) apps"
        return store.collapsed ? "\(apps) tucked away" : "\(apps) showing"
    }

    private func banner(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .font(.caption).foregroundStyle(.orange)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.bottom, 12)
    }

    private func row(_ app: AppRow) -> some View {
        HStack(spacing: 10) {
            if let icon = app.icon {
                Image(nsImage: icon).resizable().frame(width: 22, height: 22)
            } else {
                Image(systemName: "app.dashed").frame(width: 22, height: 22)
            }
            Text(app.name).lineLimit(1)
            Spacer()
            Toggle("Hide \(app.name)", isOn: Binding(
                get: { store.hidden.contains(app.id) },
                set: { store.setHidden(app.id, $0) }))
                .toggleStyle(.switch).controlSize(.mini).labelsHidden()
        }
        .padding(.horizontal, 8).frame(height: 34)
    }

    private var helperSection: some View {
        Group {
            Button { showsHelpers.toggle() } label: {
                HStack {
                    Text("Helpers and system apps")
                    Spacer()
                    Image(systemName: showsHelpers ? "chevron.up" : "chevron.down").imageScale(.small)
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8).frame(height: 34).contentShape(.rect)
            }
            .buttonStyle(.plain)
            if showsHelpers { ForEach(helpers) { row($0) } }
        }
    }

    private var settings: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Hide again")
                Spacer()
                Picker("Hide again", selection: Binding(get: { store.autoHide }, set: store.setAutoHide)) {
                    Text("Never").tag(0)
                    ForEach([5, 10, 30], id: \.self) { Text("After \($0) seconds").tag($0) }
                }
                .labelsHidden().fixedSize()
            }
            HStack {
                Text("Start at login")
                Spacer()
                Toggle("Start at login", isOn: Binding(get: { store.startsAtLogin }, set: store.setStartsAtLogin))
                    .toggleStyle(.switch).controlSize(.mini).labelsHidden()
            }
            HStack {
                Text("No permissions needed").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
        }
        .padding(14)
    }
}
