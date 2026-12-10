import SwiftUI

/// 调试定位使用须知（每次进入都显示）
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
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.title)
                        .foregroundStyle(.orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("调试定位使用须知").font(.title3.bold())
                        Text("请阅读后再使用").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 6)

                ForEach(points, id: \.0) { title, text in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(LocusTheme.accent)
                        Text(text).font(.callout).lineSpacing(3)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Button {
                    onAgree()
                } label: {
                    Text("同意并开始")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(LocusTheme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)

                Button("不同意，返回") { onDecline() }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 10)
            }
            .padding(20)
        }
        .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
        .navigationTitle("调试定位")
        .navigationBarTitleDisplayMode(.inline)
    }
}
