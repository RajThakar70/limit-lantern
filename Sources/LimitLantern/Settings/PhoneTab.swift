import SwiftUI

struct PhoneTab: View {
    @State private var push = PhonePush.load()
    @State private var result = ""

    var body: some View {
        Form {
            Section("Phone alerts through ntfy") {
                Toggle("Also send alerts to my phone", isOn: $push.isOn)
                LabeledContent("Topic") {
                    Text(push.topic).font(.caption.monospaced()).textSelection(.enabled)
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(push.topic, forType: .string)
                    }
                }
                TextField("Server", text: $push.server)
                LabeledContent("Test") {
                    Text(result).foregroundStyle(Theme.Colors.dim)
                    Button("Send test") {
                        Task {
                            result = "Sending…"
                            result = await push.send(Notice(id: "test", title: "Limit Lantern",
                                                            body: "Phone alerts work."))
                        }
                    }
                }
                Button("New topic") { push.topic = PhonePush.newTopic() }
            }
            .listRowBackground(Theme.Colors.card)
            Section("Set up") {
                Text("1. Install the free ntfy app on your phone.\n2. Add a subscription with the topic above.\n"
                     + "3. Switch this on and press Send test.")
                Text("Keep the topic private: anyone who has it can read your alerts. Alert text passes "
                     + "through the server above. No email, password or token is sent. This Mac must be awake.")
                    .font(Theme.Fonts.caption).foregroundStyle(Theme.Colors.dim)
            }
            .listRowBackground(Theme.Colors.card)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .onChange(of: push) { push.save() }
    }
}
