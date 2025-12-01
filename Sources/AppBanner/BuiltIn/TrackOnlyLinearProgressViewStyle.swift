import SwiftUI

extension ProgressViewStyle where Self == TrackOnlyLinearProgressViewStyle {
    static var trackOnlyLinear: Self { Self() }
}

struct TrackOnlyLinearProgressViewStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        
        if let fractionCompleted = configuration.fractionCompleted {
            Capsule()
                .foregroundStyle(.tint)
                .frame(height: 2)
                .containerRelativeFrame(.horizontal, alignment: .leading) { length, _ in
                    length * fractionCompleted
                }
        }
    }
}
