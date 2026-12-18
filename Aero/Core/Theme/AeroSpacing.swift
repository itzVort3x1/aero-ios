import CoreGraphics

/// 8pt baseline spacing and HIG accessibility target tokens for iOS layouts.
public struct AeroSpacing: Sendable {
    public let xxs: CGFloat = 4
    public let xs: CGFloat = 8
    public let sm: CGFloat = 10
    public let md: CGFloat = 14
    public let lg: CGFloat = 18
    public let xl: CGFloat = 20
    public let xxl: CGFloat = 24
    public let screenHorizontal: CGFloat = 20
    public let screenVertical: CGFloat = 12
    public let minTouchTarget: CGFloat = 48
    public let iosMinTouchTarget: CGFloat = 44
    public let primaryButtonHeight: CGFloat = 52

    public static let `default` = AeroSpacing()
}
