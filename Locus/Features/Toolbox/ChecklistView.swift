import SwiftUI

/// 场控清单：开播流程逐项打勾
struct ChecklistView: View {
    @AppStorage("check.list") private var stored = """
    改价 / 设置福袋|0
    检查网络与麦克风|0
    打开提词器|0
    准备暖场素材|0
    开播前 5 分钟预热|0
    上第一波链接|0
    """

    @State private var items: [(String, Bool)] = []
    @State private var newItem = ""

    var body: some View {
        List {
            Section("开播流程（\(items.filter { $0.1 }.count)/\(items.count)）") {
                ForEach(Array(items.enumerated()), id: \.offset) { idx, item in
                    Button {
                        items[idx].1.toggle(); save()
                    } label: {
                        HStack {
                            Image(systemName: item.1 ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(item.1 ? .green : .secondary)
                            Text(item.0)
                                .strikethrough(item.1)
                                .foregroundStyle(item.1 ? .secondary : .primary)
                            Spacer()
                        }
                    }
                }
                .onDelete { idx in
                    items.remove(atOffsets: idx); save()
                }
            }
            Section("新增一项") {
                TextField("例如：准备抽奖奖品", text: $newItem)
                Button("添加") {
                    let t = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !t.isEmpty else { return }
                    items.append((t, false)); newItem = ""; save()
                }
            }
            Section {
                Button("全部重置") {
                    items = items.map { ($0.0, false) }; save()
                }
            }
        }
        .navigationTitle("场控清单")
        .onAppear(perform: load)
    }

    private func load() {
        guard items.isEmpty else { return }
        items = stored.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: "|")
            guard parts.count == 2 else { return nil }
            return (String(parts[0]), parts[1] == "1")
        }
    }

    private func save() {
        stored = items.map { "\($0.0)|\($0.1 ? 1 : 0)" }.joined(separator: "\n")
    }
}

/// 礼物记账：一场直播的收入记录
struct GiftLedgerView: View {
    @AppStorage("ledger.json") private var stored = "[]"
    @State private var records: [Record] = []
    @State private var name = ""
    @State private var amount = ""

    struct Record: Codable, Identifiable {
        var id = UUID()
        let name: String
        let amount: Double
        let date: Date
    }

    private var total: Double { records.reduce(0) { $0 + $1.amount } }

    var body: some View {
        List {
            Section("本场合计") {
                HStack {
                    Text("¥\(String(format: "%.2f", total))").font(.system(size: 34, weight: .bold, design: .rounded))
                    Spacer()
                    Text("\(records.count) 笔").foregroundStyle(.secondary)
                }
            }
            Section("记账") {
                TextField("礼物名称（如：小心心 x10）", text: $name)
                TextField("金额", text: $amount).keyboardType(.decimalPad)
                Button("记一笔") { add() }
            }
            Section("明细") {
                if records.isEmpty {
                    Text("还没有记录").foregroundStyle(.secondary)
                }
                ForEach(records) { r in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(r.name).font(.callout)
                            Text(r.date, style: .time).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("¥\(String(format: "%.2f", r.amount))").monospacedDigit()
                    }
                }
                .onDelete { idx in
                    records.remove(atOffsets: idx); save()
                }
            }
        }
        .navigationTitle("礼物记账")
        .onAppear(perform: load)
    }

    private func add() {
        let value = Double(amount) ?? 0
        let n = name.trimmingCharacters(in: .whitespaces)
        guard value > 0, !n.isEmpty else { return }
        records.insert(Record(name: n, amount: value, date: Date()), at: 0)
        name = ""; amount = ""; save()
    }

    private func load() {
        guard let d = stored.data(using: .utf8),
              let arr = try? JSONDecoder().decode([Record].self, from: d) else { return }
        records = arr
    }

    private func save() {
        if let d = try? JSONEncoder().encode(records) {
            stored = String(data: d, encoding: .utf8) ?? "[]"
        }
    }
}
