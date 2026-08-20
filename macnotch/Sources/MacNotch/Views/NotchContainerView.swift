import SwiftUI

struct NotchContainerView: View {
    @ObservedObject var viewModel: NotchViewModel

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if viewModel.isExpanded {
                    ExpandedNotchView(viewModel: viewModel)
                        .frame(width: viewModel.expandedSize.width, height: viewModel.expandedSize.height)
                } else {
                    CollapsedNotchView(viewModel: viewModel)
                        .frame(width: viewModel.collapsedSize.width, height: viewModel.collapsedSize.height)
                }
            }
            .background(
                RoundedRectangle(cornerRadius: viewModel.isExpanded ? 22 : 12, style: .continuous)
                    .fill(Color.black)
            )
            .clipShape(RoundedRectangle(cornerRadius: viewModel.isExpanded ? 22 : 12, style: .continuous))
            .onHover { viewModel.handleHover($0) }
            .onTapGesture { viewModel.toggleByClick() }
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.isExpanded)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
