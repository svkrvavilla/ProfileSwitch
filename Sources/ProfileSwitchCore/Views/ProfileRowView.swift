import SwiftUI

struct ProfileRowView: View {
    let profile: BrowserProfile
    let icon: NSImage?
    let showBrowserPrefix: Bool
    let isSelected: Bool
    let isPinned: Bool
    let isHovered: Bool
    let hasClipboardURL: Bool
    let onHoverChange: (Bool) -> Void
    let onSelectDefault: () -> Void
    let onLaunch: () -> Void
    let onOpenClipboard: () -> Void
    let onTogglePin: () -> Void
    let onCopyID: () -> Void
    let onRevealInFinder: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            Button(action: onSelectDefault) {
                HStack(spacing: 8) {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.5))

                    if let icon {
                        Image(nsImage: icon)
                            .resizable()
                            .interpolation(.high)
                            .frame(width: 18, height: 18)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 5) {
                            Text(showBrowserPrefix ? profile.summaryLabel : profile.displayTitle)
                                .font(.system(size: 12.5, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            if profile.isManual && !showBrowserPrefix {
                                Text("MANUAL")
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 3))
                            } else if profile.isBrowserDefault && !profile.isSingleAppFallback && !showBrowserPrefix {
                                Text("LAST")
                                    .font(.system(size: 7.5, weight: .bold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 3))
                            }
                        }

                        if let subtitle = profile.subtitle {
                            Text(subtitle)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isHovered || isPinned {
                Button(action: onTogglePin) {
                    Image(systemName: isPinned ? "star.fill" : "star")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(isPinned ? Color.yellow : Color.secondary.opacity(0.8))
                        .frame(width: 22, height: 22)
                        .background(
                            isHovered ? Color.primary.opacity(0.08) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 5)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPinned ? "Unpin \(profile.summaryLabel)" : "Pin \(profile.summaryLabel)")
                .help(isPinned ? "Unpin from top" : "Pin to top")
            }

            Button(action: onLaunch) {
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(isHovered || isSelected ? .primary : .secondary)
                    .frame(width: 24, height: 24)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(isHovered ? Color.primary.opacity(0.12) : (isSelected ? Color.accentColor.opacity(0.16) : Color.clear))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(profile.summaryLabel) directly")
            .help("Open \(profile.summaryLabel) directly")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    isSelected
                        ? Color.accentColor.opacity(0.16)
                        : (isHovered ? Color.primary.opacity(0.07) : Color.clear)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(
                    isSelected ? Color.accentColor.opacity(0.32) : Color.clear,
                    lineWidth: 0.75
                )
        )
        .onHover(perform: onHoverChange)
        .contextMenu {
            Button("Set as Default", action: onSelectDefault)
            Button("Open Profile", action: onLaunch)
            Button("Open URL from Clipboard", action: onOpenClipboard)
                .disabled(!hasClipboardURL)
            Divider()
            Button(isPinned ? "Unpin from Top" : "Pin to Top", action: onTogglePin)
            Button("Copy Profile ID", action: onCopyID)
            Button("Reveal Browser in Finder", action: onRevealInFinder)
        }
    }
}
