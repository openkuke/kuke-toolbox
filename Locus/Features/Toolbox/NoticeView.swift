import SwiftUI
import DesignFoundation

struct NoticeView: View {
    let onAgree: () -> Void
    let onDecline: () -> Void

    private let points: [(String, String)] = [
        ("用途限定", "本功能仅供开发者调试定位或授权测试使用，请勿用于任何违法用途。"),
        ("常见违法用途", "包括但不限于：考勤作弊、诈骗、伪造行程记录、规避监管。"),
        ("数据处理", "所有位置修改只在本机生效，本程序不收集、不上传你的位置数据。"),
        ("责任", "使用本功能产生的一切后果由你自行承担，与开发者无关。"),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.title2)
                        .foregroundStyle(Color(hex: 0x8A6D3B))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("调试定位使用须知").font(.headline)
                        Text("请阅读后再使用").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(.top, 4)

                ForEach(points, id: \.0) { title, text in
                    DFCard {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(hex: 0x5B6B82))
                            Text(text)
                                .font(.callout)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 2)
                    }
                }

                DFButton("同意并开始") { onAgree() }
                    .padding(.top, 6)

                Button("不同意，返回") { onDecline() }
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 12)
            }
            .padding(16)
        }
        .background(Color(hex: 0xF4F5F7).ignoresSafeArea())
        .navigationTitle("调试定位")
        .navigationBarTitleDisplayMode(.inline)
    }
}
