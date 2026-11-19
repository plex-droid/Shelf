import SwiftUI
import SwiftData

struct NewSmartShelfSheet: View {
    let modelContext: ModelContext
    @Binding var isPresented: Bool
    @State private var name = ""
    @State private var rules: [SmartRule] = [SmartRule(field: .type, op: .equals, value: "link")]
    @State private var selectedField: SmartRuleField = .type
    @State private var selectedOp: SmartRuleOperator = .equals
    @State private var valueText = ""

    var body: some View {
        VStack(spacing: 16) {
            Text("New Smart Shelf").font(.headline)
            TextField("Name", text: $name)
            Divider()
            Text("Rules (all must match)").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(rules) { rule in
                HStack {
                    Text("\(rule.field.label) \(rule.op.label) \(rule.value)")
                        .font(.caption)
                    Spacer()
                    Button(role: .destructive) {
                        rules.removeAll { $0.id == rule.id }
                    } label: { Image(systemName: "minus.circle") }
                        .buttonStyle(.borderless)
                }
            }
            HStack {
                Picker("Field", selection: $selectedField) {
                    ForEach(SmartRuleField.allCases) { f in Text(f.label).tag(f) }
                }
                Picker("Op", selection: $selectedOp) {
                    ForEach(SmartRuleOperator.allCases) { o in Text(o.label).tag(o) }
                }
                TextField("Value", text: $valueText)
                Button("Add Rule") {
                    rules.append(SmartRule(field: selectedField, op: selectedOp, value: valueText))
                    valueText = ""
                }
                .disabled(valueText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            HStack {
                Button("Cancel") { isPresented = false }
                Button("Create") {
                    let ss = SmartShelf(name: name, rules: rules)
                    modelContext.insert(ss)
                    try? modelContext.save()
                    isPresented = false
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || rules.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 520, height: 420)
    }
}
