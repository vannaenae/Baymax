import SwiftUI

struct WindowSnapModuleView: View {
    private let columns = [GridItem(.adaptive(minimum: 44), spacing: 6)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Window Snap", systemImage: "rectangle.split.2x1")
                .font(.system(size: 11, weight: .semibold))

            if !WindowSnapManager.hasAccessibilityPermission {
                Button("Grant Accessibility Access") {
                    WindowSnapManager.requestAccessibilityPermission()
                }
                .font(.system(size: 10))
            }

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(SnapZone.allCases) { zone in
                    Button {
                        WindowSnapManager.snapFrontmostWindow(to: zone)
                    } label: {
                        Image(systemName: zone.symbolName)
                            .font(.system(size: 14))
                            .frame(width: 40, height: 32)
                            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .help(zone.rawValue)
                }
            }
        }
    }
}
