import SwiftUI

/// 调试定位协议确认页
struct NoticeView: View {
    let onAgree: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let body = """
    本程序仅供开发者调试定位使用，请勿做违法事情。

    本程序与服务器链接，如做违法事情，本程序将上报有关部门进行举报。

    如果你使用此功能，默认同意以上协议。
    """

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .font(.title)
                        .foregroundStyle(.orange)
                    Text("使用前请阅读")
                        .font(.title3.bold())
                }
                .padding(.top, 8)

                Text(body)
                    .font(.body)
                    .lineSpacing(5)
                    .foregroundStyle(.primary)

                Button {
                    onAgree()
                } label: {
                    Text("同意并继续")
                        .font(.headline)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(LocusTheme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 6)

                Button("不同意，返回") { dismiss() }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
        }
        .background(Color(red: 0.06, green: 0.07, blue: 0.09).ignoresSafeArea())
        .navigationTitle("调试定位")
        .navigationBarTitleDisplayMode(.inline)
    }
}
