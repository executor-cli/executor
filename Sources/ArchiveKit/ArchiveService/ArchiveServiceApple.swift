#if os(macOS)
import AppleArchive
import Compression
import Foundation
import Path
import System

struct ArchiveServiceApple: ArchiveService {
    func archive(
        _ source: AbsolutePath,
        into destination: AbsolutePath = AbsolutePath.temporary,
        named: String = "archive.aar"
    ) throws {
        let destinationPath = destination.path
        // Create the File Stream to Write the Compressed File
        let split = named.split(separator: ".").map { String($0) }
        let fileName = split.first ?? "archive"
        let fileExtension = split.last ?? "arr"

        let archiveDestination = destinationPath
            .appending(components: fileName)
            .appendingPathExtension(fileExtension)
            .path()
        let archiveFilePath = FilePath(archiveDestination)

        guard let writeFileStream = ArchiveByteStream.fileStream(
            path: archiveFilePath,
            mode: .writeOnly,
            options: [.create],
            permissions: FilePermissions(rawValue: 0o600)
        ) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? writeFileStream.close()
        }

        // Create the Compression Stream
        guard let compressStream = ArchiveByteStream.compressionStream(
            using: .lzfse,
            writingTo: writeFileStream
        ) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? compressStream.close()
        }

        // Create the Encoding Stream
        guard let encodeStream = ArchiveStream.encodeStream(writingTo: compressStream) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? encodeStream.close()
        }

        // Define the Header Keys
        guard let keySet = ArchiveHeader.FieldKeySet("TYP,PAT,LNK,DEV,DAT,UID,GID,MOD,FLG,MTM,BTM,CTM") else {
            throw ArchiveError.archiveFailure
        }

        // Compress the Directory Contents
        guard let source = FilePath(source.path) else {
            throw ArchiveError.compressDirectoryContents
        }

        do {
            try encodeStream.writeDirectoryContents(
                archiveFrom: source,
                keySet: keySet
            )
        } catch {
            throw ArchiveError.archiveFailure
        }

        print("Folder archived at \(archiveDestination)")
    }

    func unarchive(
        _ source: AbsolutePath,
        named: String = "archive.arr"
    ) throws {
        let source = source.path

        let split = named.split(separator: ".").map { String($0) }
        let fileName = split.first ?? "archive"
        let fileExtension = split.last ?? "arr"

        // Create the File Stream to Read the Source Archive
        let archiveSource = source.appending(component: fileName)
            .appendingPathExtension(fileExtension)
            .path()
        let archiveFilePath = FilePath(archiveSource)

        guard let readFileStream = ArchiveByteStream.fileStream(
            path: archiveFilePath,
            mode: .readOnly,
            options: [],
            permissions: FilePermissions(rawValue: 0o600)
        ) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? readFileStream.close()
        }

        // Create the Decompression Stream
        guard let decompressStream = ArchiveByteStream.decompressionStream(
            readingFrom: readFileStream
        ) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? decompressStream.close()
        }

        // Create the Decoding Stream
        guard let decodeStream = ArchiveStream.decodeStream(readingFrom: decompressStream) else {
            print("unable to create decode stream")
            throw ArchiveError.archiveFailure
        }

        defer {
            try? decodeStream.close()
        }

        // Specify the Destination
        let decompressPath = source.appending(component: named).path()

        if !FileManager.default.fileExists(atPath: decompressPath) {
            try FileManager
                .default
                .createDirectory(
                    atPath: decompressPath,
                    withIntermediateDirectories: false
                )
        }

        let decompressDestination = FilePath(decompressPath)

        // Create the Extract Stream
        guard let extractStream = ArchiveStream.extractStream(
            extractingTo: decompressDestination,
            flags: []
        ) else {
            throw ArchiveError.archiveFailure
        }

        defer {
            try? extractStream.close()
        }

        // Decompress and Extract the Archived Directory
        _ = try ArchiveStream.process(
            readingFrom: decodeStream,
            writingTo: extractStream
        )
    }
}
#endif
