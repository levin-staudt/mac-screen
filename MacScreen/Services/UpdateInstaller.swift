import Foundation

struct UpdateInstaller: Sendable {
    let target: URL
    let publicKey: Data

    private static func fetch(_ url: URL, maxSize: Int) async throws -> Data {
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        request.setValue("Mac-Screen-Updater", forHTTPHeaderField: "User-Agent")
        let (file, response) = try await URLSession.shared.download(for: request)
        defer { try? FileManager.default.removeItem(at: file) }
        guard let http = response as? HTTPURLResponse else { throw UpdateError.metadata }
        guard http.statusCode == 200 else { throw UpdateError.request(http.statusCode) }
        let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize
        guard let size, size > 0, size <= maxSize else { throw UpdateError.incomplete }
        return try Data(contentsOf: file)
    }

    static func check(current: String) async throws -> UpdateRelease? {
        let json = try await fetch(UpdateRelease.endpoint, maxSize: 2_000_000)
        return try UpdateRelease.newer(in: json, than: current)
    }

    func prepare(_ release: UpdateRelease) async throws -> StagedUpdate {
        let name = UpdateRelease.archiveName
        async let signature = Self.fetch(release.asset(name + ".sig"), maxSize: 64)
        async let archive = Self.fetch(release.asset(name), maxSize: 64 * 1024 * 1024)
        return try await stage(archive, signature: signature, version: release.version)
    }

    func stage(_ data: Data, signature: Data, version: String) throws -> StagedUpdate {
        try UpdateRelease.verify(data, signature: signature, publicKey: publicKey)
        let files = FileManager.default
        guard target.pathExtension == "app",
              files.isWritableFile(atPath: target.deletingLastPathComponent().path),
              try target.resourceValues(forKeys: [.volumeIsReadOnlyKey]).volumeIsReadOnly != true else {
            throw UpdateError.notWritable
        }
        // Keep the staging area on the same volume so the final exchange is atomic.
        let directory = try files.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                      appropriateFor: target, create: true)
        do {
            let zip = directory.appending(path: UpdateRelease.archiveName)
            try data.write(to: zip)
            try run("/usr/bin/ditto", ["-x", "-k", zip.path, directory.path])
            let app = directory.appending(path: "Mac Screen.app")
            try run("/usr/bin/codesign", ["--verify", "--strict", "--deep", "--all-architectures", app.path])
            let plist = try Data(contentsOf: app.appending(path: "Contents/Info.plist"))
            let info = try PropertyListSerialization.propertyList(from: plist, format: nil) as? [String: Any]
            guard info?["CFBundleIdentifier"] as? String == "de.levin.MacScreen",
                  info?["CFBundleShortVersionString"] as? String == version,
                  info?["CFBundleExecutable"] as? String == "Mac Screen",
                  let minimum = info?["LSMinimumSystemVersion"] as? String,
                  let required = AppVersion(minimum),
                  let installed = AppVersion(ProcessInfo.processInfo.operatingSystemVersion.versionString),
                  installed >= required else { throw UpdateError.invalidApp }
            return StagedUpdate(target: target, directory: directory)
        } catch {
            try? files.removeItem(at: directory)
            throw error
        }
    }

    private func run(_ path: String, _ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw UpdateError.invalidApp }
    }
}

private extension OperatingSystemVersion {
    var versionString: String { "\(majorVersion).\(minorVersion).\(patchVersion)" }
}

struct StagedUpdate: Sendable {
    let target: URL
    let directory: URL
    private var replacement: URL { directory.appending(path: "Mac Screen.app") }

    @MainActor
    func install(relaunch: (URL) async throws -> Void) async throws {
        let files = FileManager.default
        guard renamex_np(target.path, replacement.path, UInt32(RENAME_SWAP)) == 0 else {
            try? files.removeItem(at: directory)
            throw UpdateError.notWritable
        }
        do {
            try await relaunch(target)
        } catch {
            guard renamex_np(target.path, replacement.path, UInt32(RENAME_SWAP)) == 0 else {
                throw UpdateError.rollback(replacement.path)
            }
            try? files.removeItem(at: directory)
            throw UpdateError.restart
        }
        try? files.removeItem(at: directory)
    }
}
