import CryptoKit
import Foundation
import Testing

struct UpdateTests {
    private func release(tag: String = "v1.10.0", prerelease: Bool = false, draft: Bool = false,
                         signed: Bool = true) throws -> Data {
        var assets = [["name": "Mac-Screen.zip", "browser_download_url": "https://example.org/untrusted"]]
        if signed { assets.append(["name": "Mac-Screen.zip.sig"]) }
        return try JSONSerialization.data(withJSONObject: [
            "tag_name": tag, "prerelease": prerelease, "draft": draft, "assets": assets
        ])
    }

    @Test func onlyNewerStableVersionsFromThisRepository() throws {
        let data = try release()
        let next = try #require(try UpdateRelease.newer(in: data, than: "1.9.9"))
        #expect(next.asset("Mac-Screen.zip").absoluteString ==
                "https://github.com/levin-staudt/mac-screen/releases/download/v1.10.0/Mac-Screen.zip")
        #expect(try UpdateRelease.newer(in: data, than: "1.10.0") == nil)
        #expect(try UpdateRelease.newer(in: data, than: "1.11.0") == nil)
        #expect(try UpdateRelease.newer(in: release(tag: "v1.0.0", signed: false), than: "1.0") == nil)
        for invalid in try [release(tag: "v2.0-beta"), release(tag: "v2.0/other"), release(tag: "v2..1"),
                            release(prerelease: true), release(draft: true), release(signed: false)] {
            #expect(throws: UpdateError.self) { try UpdateRelease.newer(in: invalid, than: "1.0") }
        }
    }

    @Test func onlyAuthenticArchivesAreAccepted() throws {
        let key = Curve25519.Signing.PrivateKey()
        let archive = Data("release".utf8)
        let signature = try key.signature(for: archive)
        let pinned = key.publicKey.rawRepresentation
        try UpdateRelease.verify(archive, signature: signature, publicKey: pinned)
        let other = Curve25519.Signing.PrivateKey()
        let wrongSignature = try other.signature(for: archive)
        #expect(throws: UpdateError.self) {
            try UpdateRelease.verify(archive, signature: wrongSignature, publicKey: pinned)
        }
        #expect(throws: UpdateError.self) {
            try UpdateRelease.verify(archive + Data([1]), signature: signature, publicKey: pinned)
        }
    }

    @Test(arguments: [true, false]) @MainActor
    func installOrRollBack(restartSucceeds: Bool) async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appending(path: UUID().uuidString)
        let target = root.appending(path: "Mac Screen.app")
        let staging = root.appending(path: "Staging")
        let candidate = staging.appending(path: "Mac Screen.app")
        defer { try? fm.removeItem(at: root) }
        for directory in [target, candidate] {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        try Data("old".utf8).write(to: target.appending(path: "version"))
        try Data("new".utf8).write(to: candidate.appending(path: "version"))
        let update = StagedUpdate(target: target, directory: staging)
        var attempted = false
        do {
            try await update.install { url in
                attempted = true
                #expect(try Data(contentsOf: url.appending(path: "version")) == Data("new".utf8))
                if !restartSucceeds { throw CocoaError(.executableLoad) }
            }
            #expect(restartSucceeds)
        } catch UpdateError.restart {
            #expect(!restartSucceeds)
        }
        #expect(attempted)
        let installed = try Data(contentsOf: target.appending(path: "version"))
        #expect(installed == Data((restartSucceeds ? "new" : "old").utf8))
        #expect(!fm.fileExists(atPath: staging.path))
    }
}
