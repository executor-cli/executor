import Foundation

// MARK: - ListAppModel

/// A model representing the list of applications retrieved from App Store Connect.
public struct ListAppModel: Decodable, Sendable {
    /// The version of the tool used.
    public let toolVersion: String

    /// The file path to the tool.
    public let toolPath: String

    /// A success message from the tool.
    public let successMessage: String

    /// The operating system version on which the tool ran.
    public let osVersion: String

    /// The list of applications returned by the query.
    public let applications: [ApplicationModel]

    enum CodingKeys: String, CodingKey {
        case toolVersion = "tool-version"
        case toolPath = "tool-path"
        case successMessage = "success-message"
        case osVersion = "os-version"
        case applications
    }
}

// MARK: - ApplicationModel

/// A model representing metadata of an application retrieved from App Store Connect.
public struct ApplicationModel: Decodable, Sendable {
    /// The reserved bundle identifier for the application.
    public let reservedBundleIdentifier: String

    /// The WWDR (Worldwide Developer Relations) identifier associated with the app.
    public let wwdrIdentifier: String

    /// A string representing the software type (e.g., iOS, macOS, tvOS).
    public let softwareTypeEnum: String

    /// The marketing version of the application (e.g., "1.0").
    public let marketingVersion: String

    /// The technical version number of the app, if available.
    public let versionNumber: String?

    /// Indicates whether the app is opted in to the Mac App Store.
    public let didOptInToMACAppStore: String

    /// Indicates whether the app is opted in to the visionOS App Store.
    public let didOptInToXROSAppStore: String

    /// The unique Apple ID for the application on App Store Connect.
    public let applicationAppleID: String

    /// The internal application identifier used by App Store Connect.
    public let application: String

    /// The SKU (Stock Keeping Unit) number for the app.
    public let skuNumber: String

    /// The app type, such as "iOS App", "macOS App", etc.
    public let type: String

    /// The primary language configured for the application.
    public let primaryLanguage: String

    /// The Apple ID of the developer account.
    public let appleID: String

    /// The existing bundle identifier currently registered for the app.
    public let existingBundleIdentifier: String

    /// A short version string for the app, typically a simplified version display.
    public let shortVersion: String?

    /// The copyright information for the app, if provided.
    public let copyright: String?

    /// A URL pointing to the app's icon image, if available.
    public let iconURL: String?

    enum CodingKeys: String, CodingKey {
        case reservedBundleIdentifier = "ReservedBundleIdentifier"
        case wwdrIdentifier = "WWDRIdentifier"
        case softwareTypeEnum = "SoftwareTypeEnum"
        case marketingVersion = "MarketingVersion"
        case versionNumber = "Version Number"
        case didOptInToMACAppStore = "DidOptInToMacAppStore"
        case didOptInToXROSAppStore = "DidOptInToXROSAppStore"
        case applicationAppleID = "AppleID"
        case application = "Application"
        case skuNumber = "SKU Number"
        case type = "Type"
        case primaryLanguage = "Primary Language"
        case appleID = "Apple ID"
        case existingBundleIdentifier = "ExistingBundleIdentifier"
        case shortVersion = "ShortVersion"
        case copyright = "Copyright"
        case iconURL = "IconURL"
    }
}

// MARK: - ListProvider

/// A model representing the list of providers (teams) associated with an App Store Connect account.
public struct ListProvider: Decodable, Sendable {
    /// The version of the tool used.
    public let toolVersion: String

    /// The file path to the tool.
    public let toolPath: String

    /// A success message from the tool.
    public let successMessage: String

    /// The operating system version on which the tool ran.
    public let osVersion: String

    /// The list of providers returned by the query.
    public let providers: [Provider]

    enum CodingKeys: String, CodingKey {
        case toolVersion = "tool-version"
        case toolPath = "tool-path"
        case successMessage = "success-message"
        case osVersion = "os-version"
        case providers
    }
}

// MARK: - Provider

/// A model representing an individual provider (team or organization).
public struct Provider: Decodable, Sendable {
    /// The short name of the provider.
    public let providerShortname: String

    /// The public identifier for the provider.
    public let publicID: String

    /// The WWDR team ID associated with the provider.
    public let wwdrTeamID: String

    /// The full display name of the provider.
    public let providerName: String

    enum CodingKeys: String, CodingKey {
        case providerShortname = "ProviderShortname"
        case publicID = "PublicID"
        case wwdrTeamID = "WWDRTeamID"
        case providerName = "ProviderName"
    }
}
