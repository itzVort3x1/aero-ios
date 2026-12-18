import CoreGraphics

/// 8pt baseline spacing and HIG accessibility target tokens for responsive iOS layouts.
public struct AeroSpacing: Sendable {
    public let xxs: CGFloat = 4
    public let xs: CGFloat = 8
    public let sm: CGFloat = 10
    public let md: CGFloat = 12
    public let lg: CGFloat = 16
    public let xl: CGFloat = 20
    public let xxl: CGFloat = 24
    public let screenHorizontal: CGFloat = 18
    public let screenVertical: CGFloat = 10
    public let minTouchTarget: CGFloat = 44
    public let iosMinTouchTarget: CGFloat = 44
    public let primaryButtonHeight: CGFloat = 50
    public let secondaryButtonHeight: CGFloat = 46

    public static let `default` = AeroSpacing()
}
