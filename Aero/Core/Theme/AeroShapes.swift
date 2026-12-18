import CoreGraphics

/// Consistent corner radii across AERO // Travel OS cards, pills, and tickets.
public struct AeroShapes: Sendable {
    public let heroRadius: CGFloat = 24
    public let cardLargeRadius: CGFloat = 22
    public let cardRadius: CGFloat = 18
    public let buttonRadius: CGFloat = 16
    public let iconTileRadius: CGFloat = 12
    public let tagRadius: CGFloat = 8
    public let ticketNotchRadius: CGFloat = 7

    public static let `default` = AeroShapes()
}
