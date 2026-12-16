import SwiftUI

struct AlertsTab: View {
    @Bindable var store: UsageStore
    @State private var editing: AlertRule?

    var body: some View {
        Form {
            Section("Rules") {
                if store.alerts.rules.isEmpty {
                    Text("No rules. Add one to be notified.").foregroundStyle(Theme.Colors.dim)
                }
                ForEach($store.alerts.rules) { $rule in
                    HStack {
                        Toggle(rule.summary, isOn: $rule.isOn)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        Spacer()
                        Button { editing = rule } label: { Image(systemName: "pencil") }
                            .help("Edit").accessibilityLabel("Edit \(rule.summary)")
                        Button { store.alerts.rules.removeAll { $0.id == rule.id } } label: {
                            Image(systemName: "trash")
                        }
                        .help("Delete").accessibilityLabel("Delete \(rule.summary)")
                    }
                    .buttonStyle(.borderless)
                }
                Button("Add rule", systemImage: "plus") { editing = AlertRule() }
            }
            .listRowBackground(Theme.Colors.card)
            Section("Quiet hours") {
                Toggle("No notifications during these hours", isOn: quiet.isOn)
                if quiet.wrappedValue.isOn {
                    DatePicker("From", selection: time(quiet.from), displayedComponents: .hourAndMinute)
                    DatePicker("To", selection: time(quiet.to), displayedComponents: .hourAndMinute)
                    Text("Alerts are still listed under the bell.")
                        .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
                }
            }
            .listRowBackground(Theme.Colors.card)
            Section("Other alerts") {
                Toggle("New and expiring free resets", isOn: $store.alerts.freeResets)
                Toggle("On course to hit a limit within 2 hours", isOn: $store.alerts.pace)
                Toggle("Sign-in expired", isOn: $store.alerts.signIn)
                Toggle("Weekly summary, Mondays at 9:00", isOn: Binding(
                    get: { store.alerts.weekly != false }, set: { store.alerts.weekly = $0 }))
            }
            .listRowBackground(Theme.Colors.card)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .sheet(item: $editing) { rule in
            RuleEditor(rule: rule) { saved in
                if let index = store.alerts.rules.firstIndex(where: { $0.id == saved.id }) {
                    store.alerts.rules[index] = saved
                } else {
                    store.alerts.rules.append(saved)
                }
            }
        }
    }
}

extension AlertsTab {
    /// Quiet hours are absent in older settings; editing creates them.
    private var quiet: Binding<QuietHours> {
        Binding(get: { store.alerts.quiet ?? QuietHours() }, set: { store.alerts.quiet = $0 })
    }

    /// A time picker works with dates; we keep minutes after midnight.
    private func time(_ minutes: Binding<Int>) -> Binding<Date> {
        let midnight = Calendar.current.startOfDay(for: .now)
        return Binding(
            get: { Calendar.current.date(byAdding: .minute, value: minutes.wrappedValue, to: midnight) ?? midnight },
            set: {
                let parts = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minutes.wrappedValue = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
            })
    }
}

struct RuleEditor: View {
    @State var rule: AlertRule
    let save: (AlertRule) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Picker("When", selection: $rule.limit) {
                    ForEach(AlertRule.Limit.allCases) { Text($0.name).tag($0) }
                }
                Picker("Does", selection: $rule.trigger) {
                    ForEach(AlertRule.Trigger.allCases) { Text($0.name).tag($0) }
                }
                Picker("On", selection: $rule.provider) {
                    Text("All accounts").tag(ProviderID?.none)
                    ForEach(ProviderID.allCases) { Text($0.name).tag(ProviderID?.some($0)) }
                }
                switch rule.trigger {
                case .crosses:
                    number("Percent left", left($rule.percent), 0...99)
                case .resetsSoon:
                    number("Minutes before", $rule.minutes, 1...1440)
                    number("Only if left at most (%)", left($rule.onlyIfUsed), 0...100)
                case .hasReset:
                    number("Only if left at most (%)", left($rule.onlyIfUsed), 0...100)
                }
                Text(rule.summary).foregroundStyle(Theme.Colors.dim)
            }
            .formStyle(.grouped)
        .scrollContentBackground(.hidden)
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button("Save") {
                    save(rule)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(Theme.Spacing.l)
        }
        .frame(width: 420, height: 360)
        .scrollContentBackground(.hidden)
        .themed()
    }

    /// Typed or stepped, always kept inside `range`.
    /// Shows a stored "% used" as "% left".
    private func left(_ used: Binding<Int>) -> Binding<Int> {
        Binding(get: { AlertRule.leftPercent(fromStored: used.wrappedValue) },
                set: { used.wrappedValue = AlertRule.stored(fromLeft: $0) })
    }

    private func number(_ title: String, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        let clamped = Binding(get: { value.wrappedValue },
                              set: { value.wrappedValue = min(max($0, range.lowerBound), range.upperBound) })
        return Stepper(value: clamped, in: range) {
            TextField(title, value: clamped, format: .number)
        }
    }
}
