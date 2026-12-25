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
                    title("Groups")
                    ForEach(store.groups) { groupRow($0) }
                    Button("New group", systemImage: "plus") { store.addGroup() }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                        .padding(.horizontal, 8).frame(height: 34)
                    title("Apps")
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
        let rows = store.groups.count + 1 + mainApps.count + (helpers.isEmpty ? 0 : 1) + (showsHelpers ? helpers.count : 0)
        return min(CGFloat(rows) * 36 + 68, 440)
    }

    private func title(_ text: String) -> some View {
        Text(text).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            .padding(.horizontal, 8).frame(height: 22)
    }

    private func groupRow(_ group: AppGroup) -> some View {
        HStack(spacing: 10) {
            Menu {
                ForEach(AppGroup.symbols, id: \.self) { symbol in
                    Button { change(group) { $0.symbol = symbol } } label: { Image(systemName: symbol) }
                }
            } label: { Image(systemName: group.symbol) }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).frame(width: 22).help("Change icon")
            TextField("Name", text: Binding(get: { group.name }, set: { name in change(group) { $0.name = name } }))
                .textFieldStyle(.plain)
            Text(group.apps.count == 1 ? "1 app" : "\(group.apps.count) apps").font(.caption).foregroundStyle(.secondary)
            Button { store.removeGroup(group.id) } label: { Image(systemName: "trash") }
                .buttonStyle(.borderless).help("Remove group. Its icons come back.")
        }
        .padding(.horizontal, 8).frame(height: 34)
    }

    private func change(_ group: AppGroup, _ edit: (inout AppGroup) -> Void) {
        var copy = group
        edit(&copy)
        store.updateGroup(copy)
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
        let grouped = store.groups.reduce(0) { $0 + $1.apps.count }
        if store.hidden.isEmpty && grouped == 0 { return "Pick what to tuck away" }
        return "\(store.hidden.count) hidden, \(grouped) in groups"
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
            Picker(app.name, selection: Binding(get: { store.place(of: app.id) }, set: { store.move(app.id, to: $0) })) {
                Text("Shown").tag(Place.shown)
                Text("Hidden").tag(Place.hidden)
                if !store.groups.isEmpty { Divider() }
                ForEach(store.groups) { Text($0.name).tag(Place.group($0.id)) }
            }
            .labelsHidden().controlSize(.small).fixedSize()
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
