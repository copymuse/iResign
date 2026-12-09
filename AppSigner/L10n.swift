import Foundation

enum StatusLevel {
    case success
    case progress
    case error
}

enum L10n {
    static func tr(_ key: String) -> String {
        NSLocalizedString(key, tableName: "Localizable", bundle: .main, value: key, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        let pattern = tr(key)
        return String(format: pattern, locale: Locale.current, arguments: args)
    }

    enum Common {
        static var ok: String { tr("common.ok") }
        static var cancel: String { tr("common.cancel") }
        static var yes: String { tr("common.yes") }
        static var no: String { tr("common.no") }
        static var delete: String { tr("common.delete") }
        static var none: String { tr("common.none") }
        static var unknown: String { tr("common.unknown") }
    }

    enum Updates {
        static var checkErrorTitle: String { tr("updates.check_error_title") }
        static var checkErrorMessage: String { tr("updates.check_error_message") }
        static var latestVersionMessage: String { tr("updates.latest_version_message") }
        static func changelogVersionHeader(_ version: String) -> String {
            format("updates.changelog_version_header", version)
        }
        static func versionAvailable(latest: String, current: String) -> String {
            format("updates.version_available", latest, current)
        }
    }

    enum SigningStatus {
        static var signed: String { tr("signing_status.signed") }
        static var expired: String { tr("signing_status.expired") }
        static var unsigned: String { tr("signing_status.unsigned") }
    }

    enum TopBar {
        static var importIPA: String { tr("topbar.import_ipa") }
        static var importIPATooltip: String { tr("topbar.import_ipa_tooltip") }
        static var targetDevice: String { tr("topbar.target_device") }
        static var noDeviceSelected: String { tr("topbar.no_device_selected") }
        static var refreshDevicesTooltip: String { tr("topbar.refresh_devices_tooltip") }
    }

    enum Library {
        static var title: String { tr("library.title") }
        static func itemCount(_ count: Int) -> String {
            format(count == 1 ? "library.count.one" : "library.count.other", count)
        }
        static var searchPlaceholder: String { tr("library.search_placeholder") }
        static var filterAll: String { tr("library.filter.all") }
        static var filterSigned: String { tr("library.filter.signed") }
        static var filterUnsigned: String { tr("library.filter.unsigned") }
        static var contextInstall: String { tr("library.context.install") }
        static var contextReveal: String { tr("library.context.reveal") }
        static var contextRefresh: String { tr("library.context.refresh") }
        static var contextRemove: String { tr("library.context.remove") }
        static var emptySidebar: String { tr("library.empty_sidebar") }
        static var cellMissingSuffix: String { tr("library.cell_missing_suffix") }
    }

    enum Detail {
        static var emptyTitle: String { tr("detail.empty_title") }
        static var emptySubtitle: String { tr("detail.empty_subtitle") }
        static var defaultAppName: String { tr("detail.default_app_name") }
        static var installToDevice: String { tr("detail.install_to_device") }
        static var reveal: String { tr("detail.reveal") }
        static var revealTooltip: String { tr("detail.reveal_tooltip") }
        static var refreshTooltip: String { tr("detail.refresh_tooltip") }
        static var removeTooltip: String { tr("detail.remove_tooltip") }

        static var infoBundleID: String { tr("detail.info.bundle_id") }
        static var infoMinOS: String { tr("detail.info.min_ios") }
        static var infoSigning: String { tr("detail.info.signing") }
        static var infoComponents: String { tr("detail.info.components") }
        static var infoVersion: String { tr("detail.info.version") }
        static var infoFileSize: String { tr("detail.info.file_size") }
        static var infoProfile: String { tr("detail.info.profile") }
        static var infoFilePath: String { tr("detail.info.file_path") }

        static var unknownBundleID: String { tr("detail.unknown_bundle_id") }
        static func signingTeam(_ teamID: String) -> String {
            format("detail.signing_team", teamID)
        }
        static func signingExp(_ dateString: String) -> String {
            format("detail.signing_exp", dateString)
        }
        static func signingExpiredWithDate(_ dateString: String) -> String {
            format("detail.signing_expired_with_date", dateString)
        }
        static func componentsSummary(frameworks: Int, plugins: Int) -> String {
            let fw = format(frameworks == 1 ? "detail.components.framework.one" : "detail.components.framework.other", frameworks)
            let plug = format(plugins == 1 ? "detail.components.plugin.one" : "detail.components.plugin.other", plugins)
            return "\(fw) · \(plug)"
        }
        static func pathMissing(_ path: String) -> String {
            format("detail.path_missing", path)
        }
        static var installTooltipNoDevice: String { tr("detail.install_tooltip.no_device") }
        static var installTooltipFileMissing: String { tr("detail.install_tooltip.file_missing") }
        static func installTooltipNotSigned(_ status: String) -> String {
            format("detail.install_tooltip.not_signed", status)
        }
        static func installTooltipReady(appName: String, deviceName: String) -> String {
            format("detail.install_tooltip.ready", appName, deviceName)
        }
    }

    enum Signing {
        static var sectionTitle: String { tr("signing.section_title") }
        static var sourcePlaceholder: String { tr("signing.source_placeholder") }
        static var refreshProfilesTooltip: String { tr("signing.refresh_profiles_tooltip") }
        static var autoFetch: String { tr("signing.auto_fetch") }
        static var autoFetchTooltip: String { tr("signing.auto_fetch_tooltip") }
        static var entitlementsPlaceholder: String { tr("signing.entitlements_placeholder") }
        static var browse: String { tr("signing.browse") }
        static var rowSourceFile: String { tr("signing.row.source_file") }
        static var rowProfile: String { tr("signing.row.profile") }
        static var rowCertificate: String { tr("signing.row.certificate") }
        static var rowEntitlements: String { tr("signing.row.entitlements") }
        static var signApp: String { tr("signing.sign_app") }
    }

    enum Customization {
        static var sectionTitle: String { tr("customization.section_title") }
        static var bundleIDPlaceholder: String { tr("customization.bundle_id_placeholder") }
        static var displayNamePlaceholder: String { tr("customization.display_name_placeholder") }
        static var buildPlaceholder: String { tr("customization.build_placeholder") }
        static var shortVersionPlaceholder: String { tr("customization.short_version_placeholder") }
        static var noGetTaskAllow: String { tr("customization.no_get_task_allow") }
        static var noGetTaskAllowTooltip: String { tr("customization.no_get_task_allow_tooltip") }
        static var ignorePlugins: String { tr("customization.ignore_plugins") }
        static var ignorePluginsTooltip: String { tr("customization.ignore_plugins_tooltip") }
        static var autoInstall: String { tr("customization.auto_install") }
        static var autoInstallTooltip: String { tr("customization.auto_install_tooltip") }
        static var rowBundleID: String { tr("customization.row.bundle_id") }
        static var rowDisplayName: String { tr("customization.row.display_name") }
        static var rowVersion: String { tr("customization.row.version") }
        static var rowOptions: String { tr("customization.row.options") }
    }

    enum Profile {
        static var deleteTooltip: String { tr("profile.delete_tooltip") }
        static var resignOnly: String { tr("profile.resign_only") }
        static var chooseCustom: String { tr("profile.choose_custom") }
        static func expiresShort(_ dateString: String) -> String {
            format("profile.expires_short", dateString)
        }
        static func tooltipAppID(_ appID: String) -> String {
            format("profile.tooltip_app_id", appID)
        }
        static func tooltipTeamID(_ teamID: String) -> String {
            format("profile.tooltip_team_id", teamID)
        }
        static func tooltipCreated(_ dateString: String) -> String {
            format("profile.tooltip_created", dateString)
        }
        static func tooltipExpires(_ dateString: String) -> String {
            format("profile.tooltip_expires", dateString)
        }
        static func tooltipFile(_ filename: String) -> String {
            format("profile.tooltip_file", filename)
        }
        static func matchesCertTooltip(_ sha1: String) -> String {
            format("profile.matches_cert_tooltip", sha1)
        }
        static var mismatchPrefix: String { tr("profile.mismatch_prefix") }
        static func mismatchCertTooltip(_ sha1: String) -> String {
            format("profile.mismatch_cert_tooltip", sha1)
        }
        static var deleteConfirmTitle: String { tr("profile.delete_confirm_title") }
        static func deleteConfirmMessage(name: String, appID: String, teamID: String, expires: String, filename: String) -> String {
            format("profile.delete_confirm_message", name, appID, teamID, expires, filename)
        }
        static var moveToTrash: String { tr("profile.move_to_trash") }
        static var deleteFailedTitle: String { tr("profile.delete_failed_title") }
    }

    enum AutoFetch {
        static var title: String { tr("autofetch.title") }
        static var message: String { tr("autofetch.message") }
        static var fetchButton: String { tr("autofetch.fetch_button") }
        static var bundleIDLabel: String { tr("autofetch.bundle_id_label") }
        static var bundleIDPlaceholder: String { tr("autofetch.bundle_id_placeholder") }
        static var teamIDLabel: String { tr("autofetch.team_id_label") }
        static var teamIDPlaceholder: String { tr("autofetch.team_id_placeholder") }
        static var deviceLabel: String { tr("autofetch.device_label") }
        static var deviceNone: String { tr("autofetch.device_none") }
        static var missingInfoTitle: String { tr("autofetch.missing_info_title") }
        static var missingInfoMessage: String { tr("autofetch.missing_info_message") }
        static var failedTitle: String { tr("autofetch.failed_title") }
    }

    enum Device {
        static var pairedDisconnectedSuffix: String { tr("device.paired_disconnected_suffix") }
        static var defaultName: String { tr("device.default_name") }
    }

    enum Alert {
        static var xcodeCLIMissing: String { tr("alert.xcode_cli_missing") }
        static var noCertsTitle: String { tr("alert.no_certs_title") }
        static var noCertsMessage: String { tr("alert.no_certs_message") }
        static var entitlementsNotFoundTitle: String { tr("alert.entitlements_not_found_title") }
        static var entitlementsNotFoundMessage: String { tr("alert.entitlements_not_found_message") }
        static var ambiguousCertsTitle: String { tr("alert.ambiguous_certs_title") }
        static func ambiguousCertsMessage(_ output: String) -> String {
            format("alert.ambiguous_certs_message", output)
        }
        static var inputNotFoundTitle: String { tr("alert.input_not_found_title") }
        static func inputNotFoundMessage(_ path: String) -> String {
            format("alert.input_not_found_message", path)
        }
        static var codesignErrorTitle: String { tr("alert.codesign_error_title") }
        static var codesignErrorMessage: String { tr("alert.codesign_error_message") }
        static var unableToFixTitle: String { tr("alert.unable_to_fix_title") }
        static var unableToFixMessage: String { tr("alert.unable_to_fix_message") }
        static var verifyFailedTitle: String { tr("alert.verify_failed_title") }
        static var deviceInstallFailedTitle: String { tr("alert.device_install_failed_title") }
        static func deviceInstallPartialMessage(outputPath: String, error: String) -> String {
            format("alert.device_install_partial_message", outputPath, error)
        }
        static var noDeviceTitle: String { tr("alert.no_device_title") }
        static var noDeviceMessage: String { tr("alert.no_device_message") }
        static var noAppToInstallTitle: String { tr("alert.no_app_to_install_title") }
        static var noAppToInstallMessage: String { tr("alert.no_app_to_install_message") }
        static var appExpiredTitle: String { tr("alert.app_expired_title") }
        static var appUnsignedTitle: String { tr("alert.app_unsigned_title") }
        static func untrustedInstallMessage(appName: String, status: String) -> String {
            format("alert.untrusted_install_message", appName, status)
        }
        static var installAnyway: String { tr("alert.install_anyway") }
    }

    enum Status {
        static var ready: String { tr("status.ready") }
        static func foundProfiles(_ count: Int) -> String {
            format(count == 1 ? "status.found_profiles.one" : "status.found_profiles.other", count)
        }
        static func addedProfile(appID: String, expires: String) -> String {
            format("status.added_profile", appID, expires)
        }
        static func skippedProfile(appID: String, expires: String) -> String {
            format("status.skipped_profile", appID, expires)
        }
        static func foundCerts(_ count: Int) -> String {
            format(count == 1 ? "status.found_certs.one" : "status.found_certs.other", count)
        }
        static func addedCert(_ name: String) -> String {
            format("status.added_cert", name)
        }
        static func selectedProfileMatched(appID: String, certName: String) -> String {
            format("status.selected_profile_matched", appID, certName)
        }
        static func selectedProfileUnmatched(_ appID: String) -> String {
            format("status.selected_profile_unmatched", appID)
        }
        static var profileExpired: String { tr("status.profile_expired") }
        static func selectedProfile(_ appID: String) -> String {
            format("status.selected_profile", appID)
        }
        static var invalidProfile: String { tr("status.invalid_profile") }
        static var unableDeleteTemp: String { tr("status.unable_delete_temp") }
        static var unableMoveDownload: String { tr("status.unable_move_download") }
        static var errorTestingCodesign: String { tr("status.error_testing_codesign") }
        static var noCertSelected: String { tr("status.no_cert_selected") }
        static var errorCreatingTemp: String { tr("status.error_creating_temp") }
        static var errorCreatingEggDir: String { tr("status.error_creating_egg_dir") }
        static var downloadingFile: String { tr("status.downloading_file") }
        static func errorDownloadingFile(_ detail: String) -> String {
            format("status.error_downloading_file", detail)
        }
        static var extractingDeb: String { tr("status.extracting_deb") }
        static var errorProcessingDeb: String { tr("status.error_processing_deb") }
        static func unpackingData(_ ext: String) -> String {
            format("status.unpacking_data", ext)
        }
        static var errorUnpackingData: String { tr("status.error_unpacking_data") }
        static var extractingIPA: String { tr("status.extracting_ipa") }
        static var errorExtractingIPA: String { tr("status.error_extracting_ipa") }
        static var unsupportedInput: String { tr("status.unsupported_input") }
        static var copyingAppToPayload: String { tr("status.copying_app_to_payload") }
        static var errorCopyingApp: String { tr("status.error_copying_app") }
        static var payloadMissing: String { tr("status.payload_missing") }
        static var deletingEmbeddedProfile: String { tr("status.deleting_embedded_profile") }
        static var errorDeletingEmbeddedProfile: String { tr("status.error_deleting_embedded_profile") }
        static var copyingProfile: String { tr("status.copying_profile") }
        static var errorCopyingProfile: String { tr("status.error_copying_profile") }
        static var parsingEntitlements: String { tr("status.parsing_entitlements") }
        static func cannotChangeAppID(_ appID: String) -> String {
            format("status.cannot_change_app_id", appID)
        }
        static func savedEntitlements(_ path: String) -> String {
            format("status.saved_entitlements", path)
        }
        static func errorWritingEntitlements(_ detail: String) -> String {
            format("status.error_writing_entitlements", detail)
        }
        static var unableReadEntitlements: String { tr("status.unable_read_entitlements") }
        static var unableParseProfile: String { tr("status.unable_parse_profile") }
        static func changingPluginID(file: String, newID: String) -> String {
            format("status.changing_plugin_id", file, newID)
        }
        static func changingAppID(_ appID: String) -> String {
            format("status.changing_app_id", appID)
        }
        static var errorChangingAppID: String { tr("status.error_changing_app_id") }
        static func changingDisplayName(_ name: String) -> String {
            format("status.changing_display_name", name)
        }
        static var errorChangingDisplayName: String { tr("status.error_changing_display_name") }
        static func changingVersion(_ version: String) -> String {
            format("status.changing_version", version)
        }
        static var errorChangingVersion: String { tr("status.error_changing_version") }
        static func changingShortVersion(_ shortVersion: String) -> String {
            format("status.changing_short_version", shortVersion)
        }
        static var errorChangingShortVersion: String { tr("status.error_changing_short_version") }
        static func codesigningFile(_ name: String) -> String {
            format("status.codesigning_file", name)
        }
        static func codesigningFileWithEntitlements(_ name: String) -> String {
            format("status.codesigning_file_with_entitlements", name)
        }
        static func errorCodesigningFile(_ name: String) -> String {
            format("status.error_codesigning_file", name)
        }
        static func extractingEgg(_ name: String) -> String {
            format("status.extracting_egg", name)
        }
        static func compressingEgg(_ name: String) -> String {
            format("status.compressing_egg", name)
        }
        static var errorVerifyingSignature: String { tr("status.error_verifying_signature") }
        static var errorListingPayload: String { tr("status.error_listing_payload") }
        static var errorDeletingOutput: String { tr("status.error_deleting_output") }
        static var packagingIPA: String { tr("status.packaging_ipa") }
        static var errorPackagingIPA: String { tr("status.error_packaging_ipa") }
        static func errorCopyingAppex(_ path: String) -> String {
            format("status.error_copying_appex", path)
        }
        static func doneInstalled(deviceName: String, outputPath: String) -> String {
            format("status.done_installed", deviceName, outputPath)
        }
        static func signedInstallFailed(_ deviceName: String) -> String {
            format("status.signed_install_failed", deviceName)
        }
        static func doneOutput(_ outputPath: String) -> String {
            format("status.done_output", outputPath)
        }
        static func detectedBundleID(_ bundleID: String) -> String {
            format("status.detected_bundle_id", bundleID)
        }
        static func detectedBundleIDNoProfile(_ bundleID: String) -> String {
            format("status.detected_bundle_id_no_profile", bundleID)
        }
        static func refreshedProfiles(_ count: Int) -> String {
            format("status.refreshed_profiles", count)
        }
        static func fetchingProfileViaXcode(_ bundleID: String) -> String {
            format("status.fetching_profile_via_xcode", bundleID)
        }
        static func fetchedProfileWithDevice(name: String, deviceName: String) -> String {
            format("status.fetched_profile_with_device", name, deviceName)
        }
        static func fetchedProfileSelected(name: String, appID: String) -> String {
            format("status.fetched_profile_selected", name, appID)
        }
        static var failedAutoFetch: String { tr("status.failed_auto_fetch") }
        static func deletedProfile(_ name: String) -> String {
            format("status.deleted_profile", name)
        }
        static var refreshingDevices: String { tr("status.refreshing_devices") }
        static func foundDevices(_ count: Int) -> String {
            format(count == 1 ? "status.found_devices.one" : "status.found_devices.other", count)
        }
        static func targetDevice(_ name: String) -> String {
            format("status.target_device", name)
        }
        static var noTargetDevice: String { tr("status.no_target_device") }
        static func installingAppToDevice(fileName: String, deviceName: String) -> String {
            format("status.installing_app_to_device", fileName, deviceName)
        }
        static func installedAppToDevice(fileName: String, deviceName: String) -> String {
            format("status.installed_app_to_device", fileName, deviceName)
        }
        static var deviceInstallFailed: String { tr("status.device_install_failed") }
        static func inspectingFiles(_ count: Int) -> String {
            format(count == 1 ? "status.inspecting_files.one" : "status.inspecting_files.other", count)
        }
        static func loadedItem(name: String, status: String) -> String {
            format("status.loaded_item", name, status)
        }
        static func refreshingItem(_ name: String) -> String {
            format("status.refreshing_item", name)
        }
        static func refreshedItem(name: String, status: String) -> String {
            format("status.refreshed_item", name, status)
        }
    }

    enum Fetcher {
        static var xcodeNotFound: String { tr("fetcher.xcode_not_found") }
        static func workspaceCreationFailed(_ detail: String) -> String {
            format("fetcher.workspace_creation_failed", detail)
        }
        static var profileNotFoundAfterFetch: String { tr("fetcher.profile_not_found_after_fetch") }
        static var emptyBundleID: String { tr("fetcher.empty_bundle_id") }
        static var emptyTeamID: String { tr("fetcher.empty_team_id") }
        static var generatingTempProject: String { tr("fetcher.generating_temp_project") }
        static func fetchingProfile(_ bundleID: String) -> String {
            format("fetcher.fetching_profile", bundleID)
        }
        static func registeringDeviceAndFetching(_ bundleID: String) -> String {
            format("fetcher.registering_device_and_fetching", bundleID)
        }
        static func autoFetchFailedSummary(_ detail: String) -> String {
            format("fetcher.auto_fetch_failed_summary", detail)
        }
        static func appFileNotFound(_ path: String) -> String {
            format("fetcher.app_file_not_found", path)
        }
        static var noTargetDevice: String { tr("fetcher.no_target_device") }
        static func installingToDevice(_ fileName: String) -> String {
            format("fetcher.installing_to_device", fileName)
        }
        static func installFailedSummary(_ detail: String) -> String {
            format("fetcher.install_failed_summary", detail)
        }
    }
}
