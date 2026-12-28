import SwiftUI

enum ProjectCredits {
    static let project = URL(string: "https://github.com/XaviFortes/orca-unlocker-next")!
    static let original = URL(string: "https://github.com/MiningOrca/orcaunlocker")!
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development"
}

struct CreditsCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .appInfo) {
            Button("About Orca Unlocker Next") {
                let credits = NSMutableAttributedString()
                for (title, url) in [
                    ("Maintained by XaviFortes\n", ProjectCredits.project),
                    ("Original Orca Unlocker by MiningOrca", ProjectCredits.original)
                ] {
                    credits.append(NSAttributedString(string: title, attributes: [.link: url]))
                }
                NSApp.orderFrontStandardAboutPanel(options: [.credits: credits])
            }
        }
        CommandGroup(replacing: .help) {
            Link("Orca Unlocker Next on GitHub", destination: ProjectCredits.project)
            Link("Report an Issue", destination: ProjectCredits.project.appendingPathComponent("issues"))
            Divider()
            Link("Original Project by MiningOrca", destination: ProjectCredits.original)
        }
    }
}

struct ProjectFooter: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Link(destination: ProjectCredits.project) {
                Label("XaviFortes/orca-unlocker-next", systemImage: "arrow.up.right.square")
            }
            Link("Original by MiningOrca", destination: ProjectCredits.original)
                .foregroundStyle(.secondary)
        }
        .font(.caption)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
    }
}
