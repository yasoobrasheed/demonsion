import Foundation

struct DisplayConfiguration: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var width: CGFloat
    var height: CGFloat
    var createdAt: Date

    init(id: UUID = UUID(), name: String, width: CGFloat, height: CGFloat, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
        self.createdAt = createdAt
    }

    var aspectRatio: CGFloat {
        width / height
    }

    var description: String {
        "\(name): \(Int(width)) × \(Int(height))"
    }
}

class DisplayConfigurationStore: ObservableObject {
    static let shared = DisplayConfigurationStore()

    @Published var configurations: [DisplayConfiguration] = []

    private let userDefaultsKey = "DisplayConfigurations"

    init() {
        load()
    }

    func add(_ configuration: DisplayConfiguration) {
        // Check if a configuration with the same name exists
        if let index = configurations.firstIndex(where: { $0.name == configuration.name }) {
            configurations[index] = configuration
        } else {
            configurations.append(configuration)
        }
        save()
    }

    func remove(_ configuration: DisplayConfiguration) {
        configurations.removeAll { $0.id == configuration.id }
        save()
    }

    func remove(at offsets: IndexSet) {
        configurations.remove(atOffsets: offsets)
        save()
    }

    func update(_ configuration: DisplayConfiguration) {
        if let index = configurations.firstIndex(where: { $0.id == configuration.id }) {
            configurations[index] = configuration
            save()
        }
    }

    func configuration(named name: String) -> DisplayConfiguration? {
        configurations.first { $0.name == name }
    }

    private func save() {
        do {
            let data = try JSONEncoder().encode(configurations)
            UserDefaults.standard.set(data, forKey: userDefaultsKey)
        } catch {
            print("Failed to save configurations: \(error)")
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            // Try to migrate from the old shell script format
            migrateFromLegacyFormat()
            return
        }

        do {
            configurations = try JSONDecoder().decode([DisplayConfiguration].self, from: data)
        } catch {
            print("Failed to load configurations: \(error)")
            configurations = []
        }
    }

    private func migrateFromLegacyFormat() {
        // Check for legacy .config/demonsion directory
        let homeDir = FileManager.default.homeDirectoryForCurrentUser
        let legacyConfigDir = homeDir.appendingPathComponent(".config/demonsion")

        guard FileManager.default.fileExists(atPath: legacyConfigDir.path) else {
            return
        }

        do {
            let files = try FileManager.default.contentsOfDirectory(at: legacyConfigDir, includingPropertiesForKeys: nil)
            let jsonFiles = files.filter { $0.pathExtension == "json" }

            for file in jsonFiles {
                let displayName = file.deletingPathExtension().lastPathComponent
                let data = try Data(contentsOf: file)

                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let width = json["width"] as? Double,
                   let height = json["height"] as? Double {
                    let config = DisplayConfiguration(
                        name: displayName,
                        width: CGFloat(width),
                        height: CGFloat(height)
                    )
                    configurations.append(config)
                }
            }

            if !configurations.isEmpty {
                save()
                print("Migrated \(configurations.count) configurations from legacy format")
            }
        } catch {
            print("Failed to migrate legacy configurations: \(error)")
        }
    }
}
