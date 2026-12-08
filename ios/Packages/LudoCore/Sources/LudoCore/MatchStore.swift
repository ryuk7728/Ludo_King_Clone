import Foundation

public struct MatchStore: Sendable {
    public enum StoreError: Error, Equatable {
        case unsupportedVersion, invalidGame
    }

    private struct Snapshot: Codable {
        let version: Int
        let game: Game
    }

    private struct Header: Decodable {
        let version: Int
    }

    public let file: URL

    public init(file: URL) {
        self.file = file
    }

    public func load() throws -> Game? {
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return nil
        }
        let decoder = JSONDecoder()
        guard try decoder.decode(Header.self, from: data).version == 1 else {
            throw StoreError.unsupportedVersion
        }
        let game = try decoder.decode(Snapshot.self, from: data).game
        guard game.isValidSnapshot else { throw StoreError.invalidGame }
        return game
    }

    public func save(_ game: Game) throws {
        guard game.isValidSnapshot else { throw StoreError.invalidGame }
        let data = try JSONEncoder().encode(Snapshot(version: 1, game: game))
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
    }
}
