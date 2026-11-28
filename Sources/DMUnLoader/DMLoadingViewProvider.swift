//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

import SwiftUI

/// Supplies the views of a HUD: one while work runs, one for a failure and one for a success.
///
/// The library asks for a view on the main actor whenever the HUD draws that state, which can be
/// more than once for one state, so keep these methods free of side effects. Every requirement
/// has a default implementation that shows the library's view with the matching settings, so a
/// conforming type implements only what it changes. Providers are equal only to themselves.
public protocol DMLoadingViewProvider: ObservableObject, Hashable {
    /// The view shown while work runs.
    associatedtype LoadingViewType: View
    /// The view shown for a failure.
    associatedtype ErrorViewType: View
    /// The view shown for a success.
    associatedtype SuccessViewType: View
    
    /// Returns the view of a loading HUD. Called on the main actor whenever the HUD draws a
    /// loading state, possibly more than once for one state.
    @MainActor
    func getLoadingView() -> LoadingViewType
    /// Returns the view of a failure. Called on the main actor whenever the HUD draws a failure,
    /// possibly more than once for one failure.
    /// - Parameters:
    ///   - error: The failure the loading manager shows.
    ///   - onRetry: The retry action of that failure, or `nil` for a failure without one.
    ///   - onClose: Hides the HUD; the close control of the view runs it.
    @MainActor
    func getErrorView(error: any Error, onRetry: (any DMAction)?, onClose: any DMAction) -> ErrorViewType
    /// Returns the view of a success. Called on the main actor whenever the HUD draws a success,
    /// possibly more than once for one success.
    /// - Parameter object: The message passed to `showSuccess(_:provider:)`.
    @MainActor
    func getSuccessView(object: any DMLoadableTypeSuccess) -> SuccessViewType

    /// The settings that the default `getLoadingView()` gives the loading view.
    var loadingViewSettings: any DMProgressViewSettings { get }
    /// The settings that the default `getErrorView(error:onRetry:onClose:)` gives the error view.
    var errorViewSettings: any DMErrorViewSettings { get }
    /// The settings that the default `getSuccessView(object:)` gives the success view.
    var successViewSettings: any DMSuccessViewSettings { get }

    /// The look the HUD takes while it shows a state of this provider: the card it draws around
    /// the views, and, for the library's own views, their colours and layout.
    ///
    /// The default implementation returns ``DMHUDAppearance/accessible``; see there for what it
    /// guarantees and for what it leaves to the views of your own. Return
    /// ``DMHUDAppearance/standard`` to keep the look of the 1.x releases. The default settings of
    /// the three library views follow this look, so a provider that implements only this
    /// requirement gets the library's views in it.
    ///
    /// The HUD reads it once for a state, when the loading manager takes the provider and erases it
    /// with `eraseToAnyViewProvider()`, for the card and the layout. The library's default settings
    /// and views also ask for it each time a view is built, so keep the answer stable.
    var hudAppearance: DMHUDAppearance { get }
}

extension DMLoadingViewProvider {
    /// Compares two providers by identity: a provider is equal only to itself, whatever its
    /// hash.
    public static func == (lhs: Self,
                           rhs: Self) -> Bool {
        lhs === rhs
    }

    /// Hashes the identity of the provider into the provided hasher.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(self))
    }
}

public extension DMLoadingViewProvider {
    
    /// The library's loading view, with `loadingViewSettings`. Outside the HUD it takes the layout
    /// of ``hudAppearance``.
    @MainActor
    func getLoadingView() -> some View {
        DMProgressView(settings: loadingViewSettings,
                       appearanceOutsideTheHUD: hudAppearance)
    }

    /// The library's error view, with `errorViewSettings`: the error's description, Close, and
    /// Retry when `onRetry` is not `nil`. Outside the HUD it takes the layout of ``hudAppearance``.
    @MainActor
    func getErrorView(error: any Error,
                      onRetry: (any DMAction)?,
                      onClose: any DMAction) -> some View {
        DMErrorView(settings: errorViewSettings,
                    error: error,
                    onRetry: onRetry,
                    onClose: onClose,
                    appearanceOutsideTheHUD: hudAppearance)
    }
    
    /// The library's success view, with `successViewSettings`: the description of `object`.
    @MainActor
    func getSuccessView(object: any DMLoadableTypeSuccess) -> some View {
        DMSuccessView(settings: successViewSettings,
                      assosiatedObject: object)
    }
    
    // MARK: - Default Settings

    /// The settings of the library's loading view in the look of ``hudAppearance``.
    var loadingViewSettings: any DMProgressViewSettings {
        hudAppearance.loadingViewSettings
    }

    /// The settings of the library's error view in the look of ``hudAppearance``:
    /// `DMErrorDefaultViewSettings()` for ``DMHUDAppearance/accessible``.
    var errorViewSettings: any DMErrorViewSettings {
        hudAppearance.errorViewSettings
    }

    /// The settings of the library's success view in the look of ``hudAppearance``:
    /// `DMSuccessDefaultViewSettings()` for ``DMHUDAppearance/accessible``.
    var successViewSettings: any DMSuccessViewSettings {
        hudAppearance.successViewSettings
    }

    /// ``DMHUDAppearance/accessible``.
    var hudAppearance: DMHUDAppearance {
        .accessible
    }
}

/// The provider of the library's views, each with the settings it was given or those of the
/// provider's look. It conforms on the main actor, where the library asks it for views.
public class DefaultDMLoadingViewProvider: @MainActor DMLoadingViewProvider {
    /// The settings passed to the initializer, or those of the look.
    public let loadingViewSettings: any DMProgressViewSettings
    /// The settings passed to the initializer, or those of the look.
    public let errorViewSettings: any DMErrorViewSettings
    /// The settings passed to the initializer, or those of the look.
    public let successViewSettings: any DMSuccessViewSettings
    /// The look passed to the initializer.
    public let hudAppearance: DMHUDAppearance

    /// Creates a provider of the library's views with settings of your own.
    /// - Parameters:
    ///   - loadingViewSettings: Settings of the loading view. Defaults to those of `appearance`.
    ///   - errorViewSettings: Settings of the error view. Defaults to those of `appearance`.
    ///   - successViewSettings: Settings of the success view. Defaults to those of `appearance`.
    ///   - appearance: The look of the HUD while it shows a state of this provider, and of every
    ///     view that is given no settings. Defaults to ``DMHUDAppearance/accessible``.
    public init(
        loadingViewSettings: (any DMProgressViewSettings)? = nil,
        errorViewSettings: (any DMErrorViewSettings)? = nil,
        successViewSettings: (any DMSuccessViewSettings)? = nil,
        appearance: DMHUDAppearance = .accessible
    ) {
        self.loadingViewSettings = loadingViewSettings ?? appearance.loadingViewSettings
        self.errorViewSettings = errorViewSettings ?? appearance.errorViewSettings
        self.successViewSettings = successViewSettings ?? appearance.successViewSettings
        self.hudAppearance = appearance
    }

    /// Creates a provider of the library's loading, error and success views in a look of the HUD.
    ///
    /// The three view settings are those of the look.
    /// - Parameter appearance: The look of the HUD while it shows a state of this provider.
    public init(appearance: DMHUDAppearance) {
        self.loadingViewSettings = appearance.loadingViewSettings
        self.errorViewSettings = appearance.errorViewSettings
        self.successViewSettings = appearance.successViewSettings
        self.hudAppearance = appearance
    }
}
