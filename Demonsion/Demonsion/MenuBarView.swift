import SwiftUI

struct MenuBarView: View {
    @StateObject private var displayManager = DisplayManager.shared
    @StateObject private var configStore = DisplayConfigurationStore.shared
    @State private var showingAddDisplay = false
    @State private var newDisplayName = ""
    @State private var selectedSourceConfig: DisplayConfiguration?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: "rectangle.on.rectangle")
                    .font(.title2)
                Text("Demonsion")
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color.accentColor.opacity(0.1))

            Divider()

            // Current Display Info
            VStack(alignment: .leading, spacing: 8) {
                Text("Current Display")
                    .font(.caption)
                    .foregroundColor(.secondary)

                if let mainDisplay = displayManager.currentDisplay {
                    HStack {
                        Image(systemName: "display")
                        Text("\(Int(mainDisplay.width)) × \(Int(mainDisplay.height))")
                            .font(.system(.body, design: .monospaced))
                        Spacer()
                        Button("Save") {
                            newDisplayName = ""
                            showingAddDisplay = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
            .padding()

            Divider()

            // Saved Configurations
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Saved Displays")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    if selectedSourceConfig != nil {
                        Text("Select target →")
                            .font(.caption2)
                            .foregroundColor(.orange)
                    }
                }

                if configStore.configurations.isEmpty {
                    Text("No saved displays yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 20)
                } else {
                    ScrollView {
                        VStack(spacing: 4) {
                            ForEach(configStore.configurations) { config in
                                DisplayConfigRow(
                                    config: config,
                                    isSelected: selectedSourceConfig?.id == config.id,
                                    isSelectingTarget: selectedSourceConfig != nil && selectedSourceConfig?.id != config.id,
                                    onTap: {
                                        handleConfigTap(config)
                                    },
                                    onDelete: {
                                        configStore.remove(config)
                                        if selectedSourceConfig?.id == config.id {
                                            selectedSourceConfig = nil
                                        }
                                    }
                                )
                            }
                        }
                    }
                    .frame(maxHeight: 200)
                }
            }
            .padding()

            Divider()

            // Instructions
            if selectedSourceConfig == nil {
                Text("Click a display to select as source, then click another as target")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
            } else {
                Button("Cancel Selection") {
                    selectedSourceConfig = nil
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .padding(.vertical, 8)
            }

            Divider()

            // Footer
            HStack {
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button(action: checkAccessibility) {
                    Image(systemName: "lock.shield")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Check Accessibility Permissions")
            }
            .padding()
        }
        .frame(width: 320)
        .sheet(isPresented: $showingAddDisplay) {
            AddDisplaySheet(
                displayName: $newDisplayName,
                currentDisplay: displayManager.currentDisplay,
                onSave: { name in
                    if let display = displayManager.currentDisplay {
                        let config = DisplayConfiguration(
                            name: name,
                            width: display.width,
                            height: display.height
                        )
                        configStore.add(config)
                    }
                    showingAddDisplay = false
                }
            )
        }
    }

    private func handleConfigTap(_ config: DisplayConfiguration) {
        if let source = selectedSourceConfig {
            if source.id != config.id {
                // Perform resize from source to target
                WindowResizer.shared.resizeAllWindows(from: source, to: config)
                selectedSourceConfig = nil
            }
        } else {
            // Select as source
            selectedSourceConfig = config
        }
    }

    private func checkAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}

struct DisplayConfigRow: View {
    let config: DisplayConfiguration
    let isSelected: Bool
    let isSelectingTarget: Bool
    let onTap: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "display")
                .foregroundColor(isSelected ? .orange : (isSelectingTarget ? .green : .secondary))

            VStack(alignment: .leading, spacing: 2) {
                Text(config.name)
                    .font(.system(.body, design: .default))
                Text("\(Int(config.width)) × \(Int(config.height))")
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isSelected {
                Text("SOURCE")
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .cornerRadius(4)
            } else if isSelectingTarget {
                Text("→ TARGET")
                    .font(.caption2)
                    .foregroundColor(.green)
            }

            Button(action: onDelete) {
                Image(systemName: "trash")
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.orange.opacity(0.1) : (isSelectingTarget ? Color.green.opacity(0.05) : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.orange.opacity(0.3) : Color.clear, lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}

struct AddDisplaySheet: View {
    @Binding var displayName: String
    let currentDisplay: DisplayInfo?
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            Text("Save Current Display")
                .font(.headline)

            if let display = currentDisplay {
                Text("\(Int(display.width)) × \(Int(display.height))")
                    .font(.system(.title2, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            TextField("Display Name", text: $displayName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 200)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)

                Button("Save") {
                    if !displayName.isEmpty {
                        onSave(displayName)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(displayName.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 280)
    }
}

#Preview {
    MenuBarView()
}
