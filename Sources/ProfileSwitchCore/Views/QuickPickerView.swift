import SwiftUI

struct QuickPickerView: View {
    @ObservedObject var store: BrowserStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let request = store.activePickerRequest {
                VStack(alignment: .leading, spacing: 4) {
                    if let ruleName = request.matchedRuleName {
                        Text("RULE: \(ruleName.uppercased())")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(Color.accentColor)
                    }

                    Text(request.urls.first?.absoluteString ?? "")
                        .font(.system(size: 12.5, weight: .medium))
                        .lineLimit(2)
                        .truncationMode(.middle)

                    if let sourceName = store.appName(forBundleID: request.sourceBundleID) {
                        Text("From \(sourceName)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.05))
            }

            Divider()

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(store.allProfiles) { profile in
                        Button {
                            store.completePickerSelection(profile)
                        } label: {
                            HStack(spacing: 10) {
                                Image(nsImage: store.icon(for: profile.appPath))
                                    .resizable()
                                    .interpolation(.high)
                                    .frame(width: 22, height: 22)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(profile.summaryLabel)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    if let subtitle = profile.subtitle {
                                        Text(subtitle)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }

                                Spacer()

                                if store.selectedProfile?.id == profile.id {
                                    Text("Default")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(12)
            }

            Divider()

            HStack {
                Spacer()
                Button("Cancel") {
                    store.dismissPicker()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 380, height: 400)
    }
}
