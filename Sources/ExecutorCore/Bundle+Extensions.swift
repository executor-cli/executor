import Foundation

extension Bundle {
    /// Returns the file URL for the resource identified by the specified name and file extension.
    /// - Parameters:
    ///   - name: The name of the resource file. If you specify nil, the method returns the first resource
    /// file it finds with the specified extension.
    ///   - ext: The extension of the resource file. If extension is an empty string or nil, the extension is
    /// assumed not to exist and the file URL is the first file encountered that exactly matches name.
    ///   - options: Options to control the reading of data from the contents.
    /// - Returns: The data read from the Bundle location.
    public func data(
        forResource name: String,
        withExtension ext: String,
        options: Data.ReadingOptions = []
    ) throws -> Data {
        guard let url = url(forResource: name, withExtension: ext) else {
            throw NSError(domain: bundleIdentifier ?? "", code: NSFileReadNoSuchFileError)
        }

        return try Data(contentsOf: url)
    }
}

extension Bundle {
    /// Decodes a JSON resource from the bundle into the given `Decodable` type.
    /// - Parameters:
    ///   - type: The `Decodable` type to decode into.
    ///   - name: Bundle resource name (without extension).
    ///   - ext: File extension, default `"json"`.
    ///   - decodable: Decoder instance to use.
    public func json<T: Decodable>(
        _ type: T.Type,
        forResource name: String,
        withExtension ext: String = "json",
        decodable: JSONDecoder = .init()
    ) throws -> T {
        let data = try data(forResource: name, withExtension: ext, options: .mappedIfSafe)
        return try decodable.decode(
            type,
            from: data
        )
    }
}
