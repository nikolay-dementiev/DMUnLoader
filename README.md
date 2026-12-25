# DMUnLoader

A HUD for the loading, success and failure states of an iOS app, for SwiftUI and UIKit.

[![CI](https://github.com/nikolay-dementiev/DMUnLoader/actions/workflows/ci.yml/badge.svg)](https://github.com/nikolay-dementiev/DMUnLoader/actions/workflows/ci.yml)
[![Swift 6.2+](https://img.shields.io/badge/Swift-6.2%2B-orange?style=flat-square)](#requirements)
[![Platforms](https://img.shields.io/badge/Platforms-iOS_18%2B-yellowgreen?style=flat-square)](#requirements)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)
[![FOSSA Status](https://app.fossa.com/api/projects/git%2Bgithub.com%2Fnikolay-dementiev%2FDMUnLoader.svg?type=shield)](https://app.fossa.com/projects/git%2Bgithub.com%2Fnikolay-dementiev%2FDMUnLoader?ref=badge_shield)
[![Commit activity](https://img.shields.io/github/commit-activity/y/nikolay-dementiev/DMUnLoader)](https://github.com/nikolay-dementiev/DMUnLoader/graphs/commit-activity)
[![Last commit](https://img.shields.io/github/last-commit/nikolay-dementiev/DMUnLoader)](https://github.com/nikolay-dementiev/DMUnLoader/commits/main/)
[![DeepSource](https://app.deepsource.com/gh/nikolay-dementiev/DMUnLoader.svg/?label=active+issues&show_trend=true)](https://app.deepsource.com/gh/nikolay-dementiev/DMUnLoader/)
[![Codecov](https://codecov.io/gh/nikolay-dementiev/DMUnLoader/branch/main/graph/badge.svg)](https://codecov.io/gh/nikolay-dementiev/DMUnLoader)

<p align="center">
  <img src="./DocumentationAndBluePrints/Assets/DMUnLoader-main.svg?raw=true" alt="DMUnLoader: loading, success and failure for iOS, in SwiftUI and UIKit" style="max-height: 400px; aspect-ratio: 1536/1024; object-fit: scale-down;">
</p>

- [What it is](#what-it-is)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Usage](#usage)
- [Configuration](#configuration)
- [Behaviour your app must know](#behaviour-your-app-must-know)
- [Signposts](#signposts)
- [Example app and tests](#example-app-and-tests)
- [Command line](#command-line)
- [Versions and migration](#versions-and-migration)
- [Known issues](#known-issues)
- [The family](#the-family)
- [Contributing, security, licence](#contributing-security-licence)

## What it is

DMUnLoader shows one HUD at a time over a scene of your app: a spinner while work runs, then a
success, or a failure with Close and an optional Retry. A loading manager holds the state, and
your code calls it: `showLoading`, `showSuccess`, `showFailure` and `hide`. The HUD is drawn in a
window of its own above the scene, and while it is shown it takes the touches of the scene, so
the user waits for the result. The views of the states are the library's, with your settings, or
your own.

<p align="center">
  <img src="./DocumentationAndBluePrints/Assets/TestProject-ScreenRecording/Loadiing-Default+Custom-Recording.gif?raw=true" alt="Two phone screens, the default settings on the left and custom settings on the right. A tap shows the loading HUD over the blurred screen, a card with a spinner and the loading text, yellow on the right, and then a success card with a checkmark and the text Successfully completed, which hides by itself." style="max-height: 500px; aspect-ratio: 640/694; object-fit: scale-down;">
  <br>
  <sub>Recorded with a 1.x release, installed with CocoaPods then, in the look that 2.0.0 draws
  when you ask for <code>.standard</code>.</sub>
</p>

Use it when an operation blocks the screen: a sign-in, a payment, a save that the user waits for
before going on.

When not to use it:

- For progress that must not block the screen. While a HUD is shown, the content under it
  receives no touch: put a `ProgressView` in your view instead.
- For several operations at once, each with its own progress: a scene shows one state at a time.
- If your app must not contain a private API of the system. The default backdrop is the variable
  blur of DMVariableBlurView, which uses one, and DMUnLoader depends on DMVariableBlurView, so its
  code stays in your app whatever backdrop you choose. See [Backdrop](#backdrop).

## Requirements

- Swift 6.2 or later, which is Xcode 26.0 or later.
- iOS 18 or later.

What each version is verified with:

| What | How |
|---|---|
| iOS 26.5 and 26.2 (Xcode 26.6), and 18.6 (Xcode 26.3) | the tests of the package run on simulators in CI |
| iOS 26.5 (Xcode 26.6) and 18.6 (Xcode 26.3) | the tests of the example app, hosted and UI tests, run on simulators in CI |
| iPadOS 26.2 (Xcode 27.2) | the tests of the example app, two scenes included, run on an iPad simulator before each release |
| Swift 6.2 (Xcode 26.0.1) | CI compiles the library with that compiler; no test runs with it |

Several windows on an iPad, beyond the two scenes that the tests of the example app use, are not tested.

## Installation

### Swift Package Manager

In Xcode, choose File > Add Package Dependencies and enter
`https://github.com/nikolay-dementiev/DMUnLoader`. In a package manifest:

```swift
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "MyApp",
    platforms: [.iOS(.v18)],
    dependencies: [
        .package(url: "https://github.com/nikolay-dementiev/DMUnLoader.git", from: "2.0.0")
    ],
    targets: [
        .target(
            name: "MyApp",
            dependencies: [
                .product(name: "DMUnLoader", package: "DMUnLoader")
            ]
        )
    ]
)
```

DMUnLoader brings [DMAction](https://github.com/nikolay-dementiev/DMAction),
[DMCore](https://github.com/nikolay-dementiev/DMCore) and
[DMVariableBlurView](https://github.com/nikolay-dementiev/DMVariableBlurView) with it. The
libraries that only its tests use are not fetched for your app.

### CocoaPods

```ruby
pod 'DMUnLoader', '1.1.0'
```

Version 1.1.0 is the last release published to the CocoaPods trunk: the CocoaPods post of
30 November 2024 announces that the trunk stops accepting new podspecs on 2 December 2026. Later
releases come through Swift Package Manager only, and the repository has no podspec for them; the
tag 1.1.0 keeps the one of that release.

## Quick start

```swift
import DMUnLoader
import SwiftUI

@main
struct QuickStartApp: App {
    @StateObject private var loadingManager = DMLoadingManagerMain()

    var body: some Scene {
        WindowGroup {
            DMRootLoadingView(manager: loadingManager) { manager in
                LoadButton(loadingManager: manager)
            }
        }
    }
}

struct LoadButton: View {
    let loadingManager: DMLoadingManagerMain
    private let provider = DefaultDMLoadingViewProvider()

    var body: some View {
        Button("Load") {
            loadingManager.showLoading(provider: provider)
            Task {
                do {
                    let message = try await loadMessage()
                    loadingManager.showSuccess(message, provider: provider)
                } catch {
                    loadingManager.showFailure(error, provider: provider)
                }
            }
        }
    }
}

// A stand-in for your own work.
func loadMessage() async throws -> String {
    try await Task.sleep(for: .seconds(1))
    return "Loaded"
}
```

A tap shows the spinner, then the success, which hides by itself after 2 seconds.

## Usage

### SwiftUI with a manager your app owns

`DMRootLoadingView(manager:content:)`, as in the quick start, shows the HUD of the manager you
give it over the scene of the window the view is in. It needs no app delegate.
Keep the manager alive outside the view, as the `@StateObject` does, and use one such view per
scene: the HUD of each view joins the scene of that view. Another manager given in a later update
takes over the HUD. When the view moves to another window, its HUD moves with it; a window that the
host moves to another scene is not followed.

### Observation

`DMObservableLoadingManager` is for an app that keeps its state with Observation (`@State`, the
environment) and not with `ObservableObject`. It wraps a `DMLoadingManagerMain`. The manager stays the
one owner of the state: the HUD still observes it as an `ObservableObject`, its `$loadableState`
publisher is unchanged, and a manager of your own is untouched, because the facade wraps
`DMLoadingManagerMain` only. The facade holds the manager, shows its `loadableState` as a property that
Observation tracks and that you cannot set, and forwards `showLoading(provider:)`,
`showSuccess(_:provider:)`, `showFailure(_:provider:onRetry:)` and `hide()` to it. Give
`facade.manager` to `DMRootLoadingView(manager:content:)`, and read `loadableState` on the facade: a
view that reads it on the manager is not updated, because Observation does not track the manager.

```swift
import DMUnLoader
import SwiftUI

@main
struct ObservationApp: App {
    @State private var loading = DMObservableLoadingManager(manager: DMLoadingManagerMain())

    var body: some Scene {
        WindowGroup {
            DMRootLoadingView(manager: loading.manager) { _ in
                ObservationContent(loading: loading)
            }
        }
    }
}

struct ObservationContent: View {
    let loading: DMObservableLoadingManager

    var body: some View {
        VStack {
            Text(verbatim: loading.loadableState.diagnosticDescription)

            Button("Load") {
                loading.showLoading(provider: DefaultDMLoadingViewProvider())
            }
        }
    }
}
```

A view that reads `loadableState` is evaluated again when the state changes, wherever the change comes
from: the operations of the facade, those of the manager, or its auto-hide. Several facades may wrap
one manager, and each follows it. Everything runs on the main actor.

- Observation is not synchronisation and not a lossless stream of events. Measured with Xcode 27.1:
  showing a state that equals the current one again (the loading state of the same provider twice, or
  `hide()` when nothing is shown) did not notify, while the loading state of another provider and the
  `hide()` of a shown HUD did. If you need to see every change, subscribe to the `$loadableState`
  publisher of the manager, which is unchanged.
- Where to make the facade. Measured with an app built by Xcode 27.1 on iOS 18.6 and 26.5: a
  parent view that was rebuilt six times made one facade, one manager and one subscription for a child
  view with `@State private var loading = DMObservableLoadingManager(manager: DMLoadingManagerMain())`.
  The SDK decides how often the initial value of `@State` is evaluated, and no other SDK was measured.
  To not depend on it, make the facade once, in your `App` struct, which SwiftUI creates once, and pass
  it down, as the example above does.
- UIKit. A view controller that read `loadableState` in `viewWillLayoutSubviews()` was laid out again,
  with no call to `setNeedsLayout()`, when the state changed: on iOS 26.5 always; on iOS 18.6 only when
  the Info.plist of the app has `UIObservationTrackingEnabled` set to YES. Nothing else of UIKit is
  promised. Where UIKit does not track, call `withObservationTracking` yourself, which fired on both
  systems, or keep using the `$loadableState` publisher.
- `withObservationTracking` runs its `onChange` before the state changes. Measured on iOS 18.6 and
  26.5: a read of `loadableState` inside `onChange` still gave the previous state, and a read after the
  call that changed it gave the new one. So do not render from inside `onChange`: register again, and
  read, in a later turn of the main actor, as the snippet below does. Do not change the manager from
  inside `onChange` either, because the change is still in progress.

```swift
import DMUnLoader
import Observation

@MainActor
func followLoadableState(of loading: DMObservableLoadingManager, render: @escaping @MainActor (DMLoadableType) -> Void) {
    withObservationTracking {
        render(loading.loadableState)
    } onChange: {
        Task { @MainActor in
            followLoadableState(of: loading, render: render)
        }
    }
}
```

### SwiftUI with the scene delegate of DMUnLoader

An app that needs its HUD to belong to the scene, and not to one of its views, names
`DMSceneDelegateBase` as the delegate class of its scene configuration. SwiftUI then puts that
scene delegate into the environment of the views of the scene, and a view gives it the manager.
Keep the generic argument the same in the two places: with another manager type, SwiftUI finds no
such object in the environment and stops the app.

```swift
import DMUnLoader
import SwiftUI

@main
struct ExampleApp: App {
    @UIApplicationDelegateAdaptor private var delegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = DMSceneDelegateBase<DMLoadingManagerMain>.self
        return configuration
    }
}

struct RootView: View {
    @EnvironmentObject private var sceneDelegate: DMSceneDelegateBase<DMLoadingManagerMain>
    @StateObject private var loadingManager = DMLoadingManagerMain()
    private let provider = DefaultDMLoadingViewProvider()

    var body: some View {
        Button("Show success") {
            loadingManager.showSuccess("Data loaded", provider: provider)
        }
        .onAppear {
            sceneDelegate.loadingManager = loadingManager
        }
    }
}
```

### UIKit

The UIKit integration installs `DMSceneDelegateTypeUIKit` as the scene delegate.
`DMSceneDelegateHelper` supplies the root view controller and receives the loading manager. The
app declares a scene manifest, `UIApplicationSceneManifest` in its Info.plist: without one, UIKit
does not ask the app delegate for a scene configuration.

```swift
import UIKit
import DMUnLoader

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        configuration.delegateClass = DMSceneDelegateTypeUIKit<AppDelegateHelper>.self
        return configuration
    }
}

struct AppDelegateHelper: DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        LoadingViewController(loadingManager: loadingManager)
    }
}

final class LoadingViewController: UIViewController {
    private let loadingManager: DMLoadingManagerMain
    private let provider = DefaultDMLoadingViewProvider()

    init(loadingManager: DMLoadingManagerMain) {
        self.loadingManager = loadingManager
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        return nil
    }

    override func loadView() {
        let button = UIButton(type: .system)
        button.setTitle("Show success", for: .normal)
        button.addTarget(self, action: #selector(showSuccess), for: .touchUpInside)
        view = button
    }

    @objc
    private func showSuccess() {
        loadingManager.showSuccess("Data successfully loaded!", provider: provider)
    }
}
```

DMUnLoader calls the helper on the main actor. When a scene connects, the scene delegate asks it
for the loading manager with `makeLoadingManager()` and then for the root view controller. A
helper that does not declare `makeLoadingManager()` gets a `DMLoadingManagerMain` with its default
settings. Declare it to give that manager settings of your own, or to return a manager of your own;
its return type is the `Manager` of the helper. `DMSceneDelegateTypeUIKit` is the scene delegate
for a helper whose manager is `DMLoadingManagerMain`, and `DMSceneDelegateUIKit<YourHelper>` is
the one for any helper.

```swift
import DMUnLoader
import UIKit

struct PatientHelper: DMSceneDelegateHelper {
    static func makeLoadingManager() -> DMLoadingManagerMain {
        DMLoadingManagerMain(
            state: .none,
            settings: DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(5))
        )
    }

    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        UIViewController()
    }
}
```

### Showing the states

- `showLoading(provider:)` shows the spinner until the next state.
- `showSuccess(_:provider:)` shows a message: any `DMLoadableTypeSuccess`, a `String` included.
- `showFailure(_:provider:onRetry:)` shows a failure. The library's error view shows the title of
  the error settings, the error's `localizedDescription`, Close, and Retry when `onRetry` is
  given. `showFailure(_:provider:)` shows a failure without Retry.
- `hide()` removes the HUD.

Retry runs your action and leaves the HUD as it is, so the action shows the next state itself.
By default a failure with Retry also hides by itself after 2 seconds and on any tap;
[The loading manager's settings](#the-loading-managers-settings) shows how to keep it until the
user acts.

```swift
import DMUnLoader
import Foundation

@MainActor
final class DownloadModel {
    private let loadingManager: DMLoadingManagerMain
    private let provider = DefaultDMLoadingViewProvider()

    init(loadingManager: DMLoadingManagerMain) {
        self.loadingManager = loadingManager
    }

    func downloadFailed(with error: any Error) {
        let retry = DMButtonAction { [weak self] in
            self?.download()
        }
        loadingManager.showFailure(error, provider: provider, onRetry: retry)
    }

    func download() {
        loadingManager.showLoading(provider: provider)
        // Start the work again here.
    }
}
```

The provider of a state decides its views: `DefaultDMLoadingViewProvider` draws the library's
views, and [Custom views](#custom-views) shows a provider of your own.

## Configuration

### The loading manager's settings

`DMLoadingManagerDefaultSettings` holds the settings of a `DMLoadingManagerMain`. Each one
defaults to the behaviour of every release before 1.1.0:

- `autoHideDelay`: how long a success or a failure stays. 2 seconds.
- `hudDismissal`: how each kind leaves the screen, by itself or by a tap on its card or outside
  it, for a success, a failure without Retry and a failure with Retry. By default each hides
  after `autoHideDelay` and on any tap. The loading HUD stays until the next state, and taps do
  nothing.
- `hudWindowLevel`: the level of the HUD window. `.normal`.
- `backdrop`: what the HUD draws behind its card. `.variableBlur`; see [Backdrop](#backdrop).
- `onBackdropFailure`: told when the variable blur of the backdrop could not be drawn. None; see
  [Backdrop](#backdrop).

```swift
import DMUnLoader

@MainActor
func makeLoadingManager() -> DMLoadingManagerMain {
    DMLoadingManagerMain(
        state: .none,
        settings: DMLoadingManagerDefaultSettings(
            autoHideDelay: .seconds(4),
            hudDismissal: DMHUDDismissalRules(
                failureWithRetry: DMHUDDismissal(autoHide: .never, cardTapHides: false)
            ),
            backdrop: .dim()
        )
    )
}
```

Here a failure with Retry waits for the user: it leaves through Close, a tap outside its card,
or another state. Give such a manager to `DMRootLoadingView(manager:content:)`. These settings
belong to the manager, not to a view provider: 2.0.0 removed the `loadingManagerSettings` of a
provider, which the library never read.

### Backdrop

While a HUD is shown, DMUnLoader draws a backdrop behind its card. The default, `.variableBlur`,
is the backdrop of every release so far: the variable blur of
[DMVariableBlurView](https://github.com/nikolay-dementiev/DMVariableBlurView) under a black dim.
That blur runs a private filter of the system, `variableBlur` of the `CAFilter` class, which the
README of DMVariableBlurView names; read that README before you ship it. Where the system does not
offer that filter, DMVariableBlurView draws the plain blur of the system over the whole screen
instead and logs the reason under its own subsystem, unless you set a handler, see below. `.dim()`,
`.material()` and `.clear` draw with public API only. Under the system's Reduce Transparency the HUD
draws neither the blur nor a material: `.variableBlur` keeps its dim, `.material()` gives way to that
dim, and the card of the HUD is opaque.

Choosing another backdrop only stops DMUnLoader from creating the variable blur while your app
runs. DMUnLoader still depends on DMVariableBlurView, so its code, with the private names a scan
of your binary finds, stays in your app. No setting of DMUnLoader 1.1.0 removes it.

To learn that the blur could not be drawn, give the settings a handler: the argument
`onBackdropFailure` of `DMLoadingManagerDefaultSettings`, or the property of that name of settings
of your own.

```swift
import DMUnLoader
import OSLog

@MainActor
func makeLoadingManager() -> DMLoadingManagerMain {
    DMLoadingManagerMain(
        state: .none,
        settings: DMLoadingManagerDefaultSettings(
            onBackdropFailure: { failure in
                Logger(subsystem: "com.example.app", category: "hud")
                    .error("The backdrop of the HUD lost its blur: \(String(describing: failure), privacy: .public)")
            }
        )
    )
}
```

The handler runs on the main actor, with a `DMHUDBackdropFailure`: `effectUnavailable` or
`maskCreationFailed`; `invalidConfiguration` stands for a value of the blur that was not valid, which
the HUD, with its own values, does not cause. It is told for each failure that DMVariableBlurView
reports. The HUD makes a new blur view each time it appears, so a device that cannot draw the blur
reports once for each appearance of a HUD, and DMVariableBlurView can report again when the system
rebuilds the effect, for example on a change between light and dark appearance. The handler is read at
each render of the HUD, and one that you set later is used for the failures that follow: a failure that
happened while the settings had none is not reported afterwards, it went to the log. The handler
replaces the line that DMVariableBlurView writes to the log, so write one yourself if you want it. The
HUD does not change because of a failure: its state, its buttons and the way it leaves the screen stay
as they are. The handler is not called for another backdrop, nor under Reduce Transparency, where no
blur is drawn. Settings that do not set one behave as before.

The settings live as long as the loading manager, and so does the handler. A handler that holds the
manager, or an object that holds it, strongly makes a reference cycle: capture such an object weakly.

### Custom views

Conform a class to `DMLoadingViewProvider` to replace the views of the states. Every requirement
has a default, the library's view, so implement only what you change:

```swift
import DMUnLoader
import SwiftUI

final class BrandedViewProvider: DMLoadingViewProvider {
    @MainActor
    func getLoadingView() -> some View {
        ProgressView("Please wait")
            .padding()
            .background(Color.white)
    }

    @MainActor
    func getErrorView(error: any Error, onRetry: (any DMAction)?, onClose: any DMAction) -> some View {
        VStack {
            Text(error.localizedDescription)
            if let onRetry {
                Button("Try again", action: onRetry.simpleAction)
            }
            Button("Close", action: onClose.simpleAction)
        }
        .padding()
        .background(Color.white)
    }
}
```

### View settings

A provider can keep the library's views and change their settings: texts, colours, images and
layout. This one only changes the colour of the success image:

```swift
import DMUnLoader
import SwiftUI

final class MintSuccessProvider: DMLoadingViewProvider {
    var successViewSettings: any DMSuccessViewSettings {
        DMSuccessDefaultViewSettings(
            successImageProperties: SuccessImageProperties(foregroundColor: .mint)
        )
    }
}
```

`loadingViewSettings`, `errorViewSettings` and `successViewSettings` take
`DMProgressViewDefaultSettings`, `DMErrorDefaultViewSettings` and `DMSuccessDefaultViewSettings`,
or a type of your own that conforms to their protocol.

### Texts and languages

The default texts of the HUD, the failure title "An error has occurred!", "Close", "Retry" and
"Loading...", come from the string catalog of DMUnLoader and follow the language of your app. In
1.1.0 the catalog holds English only, so every language shows these English texts. A text you set
in the settings is shown as you wrote it. A text equal to an English default counts as that
default, also when you pass it yourself, and follows the catalog.

## Behaviour your app must know

### Touches

While a HUD is shown, its window takes every touch that reaches it: the windows of your app under
it receive none, whatever the backdrop. A tap on the card or outside it hides a success or a
failure as the dismissal rules say. Close hides a failure, and Retry runs your action. With no HUD
shown, every touch reaches your app.

### Threads and lifetime

The loading managers, the view providers and the root view work on the main actor: call them
there. Keep the manager alive: in a `@StateObject` of your app; the one that a helper makes is
kept by its scene delegate. The HUD keeps no replaced manager alive. Use one integration per scene: a scene whose
scene delegate of DMUnLoader holds a manager and that also shows
`DMRootLoadingView(manager:content:)` gets two HUD windows.

### Before the view is in a window

Until a `DMRootLoadingView` is in a window of a scene, its manager waits, and the HUD appears once
the view is in one.

### Accessibility

While a HUD is shown, DMUnLoader hides from assistive technology, and so from your own UI tests,
the windows of its scene at the HUD window's level or below that are open when the HUD appears,
until the HUD goes. A manager that takes over a HUD on the screen with another `hudWindowLevel`
makes the HUD work that set out again at that moment: the windows under the new level are hidden,
including one opened since the HUD appeared, and those above it are reachable. When the HUD
appears or shows another state, VoiceOver is told that the screen changed and starts at its first
element: the HUD's, unless a window above the HUD has elements. When the HUD goes, VoiceOver
returns to the element it was on, if that element is still on the screen: in a window, and not
hidden, nor under a hidden view. Otherwise VoiceOver starts at the first element of the screen.
The escape gesture hides a success or a failure as a tap outside the card does.
The loading HUD is one accessibility element named by its text, or by the default loading text
("Loading..." in English) when the text is empty or only whitespace. Reduce Motion keeps the card and
a pressed button still. VoiceOver does not read the default images; an image you supply keeps the
accessibility you give it.

A success or a failure hides after 2 seconds by default, which can be too short to reach Retry
with VoiceOver or Switch Control. An app whose users need more time keeps a failure on the screen
with `DMHUDDismissal(autoHide: .never)`, or gives it a longer delay; see
[The loading manager's settings](#the-loading-managers-settings).

#### The accessible appearance

`DMHUDAppearance.accessible` is the look of the HUD unless a provider asks for another one: an
opaque card with the library's own views in the colours of the system. For those views with the
settings of the look it guarantees, and the tests of the package measure:

- every text at a contrast of 4.5:1 or more against its card, in light and in dark mode;
- the colour of every icon, progress indicator and button outline at 3:1 or more against the card,
  and that of the failure sign and the success mark at 4.5:1;
- an opaque card in the secondary background colour of the system, which follows light and dark
  mode;
- a loading text that wraps at the width of the screen and shows in full at every text size, and a
  card taller than the screen that scrolls;
- Close and Retry one above the other at accessibility text sizes.

A provider of your own that leaves the views and their settings to the library gets all of this.
Views of your own get the card and keep the colours they have, and so do colours that your settings
name, so keeping them legible on it is yours to do. Loading settings of your own keep their
`lineLimit`, 3 unless you pass `nil`. A card that grows past the screen, or shrinks back, switches
between a plain card and a scrolling one, which builds the views inside it again.

`DMHUDAppearance.standard` is the look of the 1.x releases: white text on a gray card. It does not
reach a contrast of 4.5:1, and its loading view cuts a long text at large accessibility text sizes.
An app that has to keep that look passes it to the provider that it shows a state with:

```swift
import DMUnLoader

@MainActor
func showStandardLoading(on manager: some DMLoadingManager) {
    manager.showLoading(provider: DefaultDMLoadingViewProvider(appearance: .standard))
}
```

A provider of your own returns `.standard` from `hudAppearance`. The settings types default to the
colours of the accessible look, so settings of your own that are shown in the standard look need the
colours you want them to have, such as `.white` for the texts and a button style of your own. Views
that you give no settings take those of the look, also with
`DefaultDMLoadingViewProvider(errorViewSettings:appearance:)` and its other settings.

## Signposts

The library records signposts that a performance tool such as Instruments shows: subsystem
`DMUnLoader`, category `hud`. Record with an instrument that shows signposts, such as
`os_signpost`, and filter by the subsystem. They are recorded through
[DMCore](https://github.com/nikolay-dementiev/DMCore), which gives every interval the signpost name
`interval` and every event the name `event`; the message holds the name below, followed by the
detail where there is one.

| Message | What it marks |
|---|---|
| `state: <phase>` | The HUD window shows a state: `loading`, `success`, `failure`, `failureWithRetry` or `none`. |
| `window` | An interval: from the moment the HUD window of a scene is shown until it is removed. |
| `sceneConnect`, `sceneDisconnect` | The HUD joins a scene, or leaves it. |
| `autoHideScheduled: <milliseconds>`, `autoHideFired`, `autoHideCancelled` | The auto-hide of `DMLoadingManagerMain`. |
| `backdropFailure: <reason>` | A failure handed to `onBackdropFailure`. Without a handler there is none. |

A message holds only names of the library and numbers: no text, no error and no other value of your
app. The names and the form of the messages are diagnostics, not part of the public interface.

## Example app and tests

`Examples/DMUnLoaderExample` is an app that shows each state. Open
`DMUnLoaderExample.xcodeproj` and run one of its schemes: `DMUnLoaderExample` (SwiftUI with the
app delegate), `DMUnLoaderExample-Injected` (SwiftUI with a manager the app owns),
`DMUnLoaderExample-UIKit`, or `DMUnLoaderExample-CustomManager` (a loading manager written by the
host). The example of 1.0.x, which resolves the package through both CocoaPods and Swift Package
Manager as described in
[Using Swift Package Manager and CocoaPods with the same SDK](https://medium.com/@mykola.dementiev/how-to-seamlessly-use-swift-package-manager-spm-and-cocoapods-pod-together-with-the-same-sdk-1b80a2051c14),
remains at the tag `1.0.3`.

How the package is tested:

- Package tests: the state and the policies of the HUD, the managers and their timers, the
  adapters with hand-written spies, the views, and snapshots of the views.
- Tests hosted in the example app: the HUD windows of real scenes, two scenes on an iPad
  included, the touches they take and let through, and what the HUD draws under Reduce
  Transparency.
- UI tests: Retry, Close and taps on and outside the card, the touches that reach the app with
  and without a HUD in the four integrations, the texts in other languages and right to left,
  the failure HUD over content compared with reference pictures, and accessibility audits of the
  HUD: the audit of the default look runs every audit type, at the default text size and at the
  largest one, and leaves out only the readability of the "Loading..." label; the audit of the
  standard look also leaves out contrast and, for the loading HUD, clipped text.
- CI also lints, compares the public interface with a committed baseline, builds a consumer
  package and every Swift block of this README, of the documentation catalog and of the
  migration guide, builds the documentation, runs the tests under the Thread Sanitizer, and
  fails below a coverage floor.

## Command line

<!-- cli:begin -->
The library has no command line tool. The commands below check this repository; they come from
[DMDevKit](https://github.com/nikolay-dementiev/DMDevKit), at the release that
`Tools/Package.resolved` pins. Run them from the root of a clone; each has a script of the same name
in `Scripts/`. Their options, output and exit statuses are in
[the command reference on DMDevKit's main branch](https://github.com/nikolay-dementiev/DMDevKit/blob/main/Documentation/CLI.md),
which can be ahead of that release. `devkit <command> --help` prints the usage of a command, and
`devkit --json <command> ...` prints its result as one JSON document; the reference describes both.
Before you run one on a branch of someone else, read
[what such a run executes](CONTRIBUTING.md#the-checks).

`export-coverage` and `count-tests` read the result bundle of a package test run. Make it with the
test command of [Build and test](CONTRIBUTING.md#build-and-test), adding
`-resultBundlePath .build/results/ci/package.xcresult`; the command has `-enableCodeCoverage YES`,
which `export-coverage` needs.

`check-warnings` reads the log of a build that compiled the sources, so a second run on a built tree
is refused (status 2). Make the log with the same test command, with `clean` before `test` and
`2>&1 | tee .build/results/ci/package.log` at the end, after `mkdir -p .build/results/ci`.

`launch-example` builds the example when it is given no `--app`, and starts it with the arguments
after `--`. The ones that this library's example reads are in
[The example app](CONTRIBUTING.md#the-example-app); `--auto-hide 600 --initial-state failure` shows
a failure HUD that stays on the screen, so the screenshot has a screen that stands still.

<details>
<summary><code>lint</code>: SwiftLint at the pinned version</summary>

```sh
swift run --package-path Tools devkit lint
```

</details>
<details>
<summary><code>check-lint-contract</code>: the lint rules fire where they should</summary>

```sh
swift run --package-path Tools devkit check-lint-contract
```

</details>
<details>
<summary><code>check-lint-tool</code>: the lint tool is fetched safely</summary>

```sh
swift run --package-path Tools devkit check-lint-tool
```

</details>
<details>
<summary><code>prepare-simulator</code>: boot a simulator and print its identifier</summary>

```sh
swift run --package-path Tools devkit prepare-simulator "iPhone 17 Pro" 26.5
```

</details>
<details>
<summary><code>launch-example</code>: start the example app on a booted simulator and take a screenshot of it</summary>

```sh
swift run --package-path Tools devkit launch-example --udid "$(swift run --package-path Tools devkit prepare-simulator "iPhone 17 Pro" 26.5)" --screenshot .build/example.png --terminate -- --auto-hide 600 --initial-state failure
```

</details>
<details>
<summary><code>check-api</code>: the public interface matches the baseline</summary>

```sh
swift run --package-path Tools devkit check-api
```

</details>
<details>
<summary><code>check-release</code>: the changelog is ready for a version</summary>

```sh
swift run --package-path Tools devkit check-release 2.0.0
```

</details>
<details>
<summary><code>export-coverage</code>: the library coverage of a test run as LCOV, from its result bundle</summary>

```sh
swift run --package-path Tools devkit export-coverage .build/results/ci/package.xcresult DMUnLoader .build/results/ci/coverage.lcov
```

</details>
<details>
<summary><code>count-tests</code>: every test of the sources ran and passed, from a result bundle</summary>

```sh
swift run --package-path Tools devkit count-tests --label package .build/results/ci/package.xcresult 'Tests/*.swift'
```

</details>
<details>
<summary><code>check-wrappers</code>: the wrapper scripts forward to devkit</summary>

```sh
swift run --package-path Tools devkit check-wrappers
```

</details>
<details>
<summary><code>check-warnings</code>: a build log holds no warning from this repository's files</summary>

```sh
swift run --package-path Tools devkit check-warnings .build/results/ci/package.log
```

</details>
<!-- cli:end -->

## Versions and migration

DMUnLoader follows semantic versioning. [CHANGELOG.md](CHANGELOG.md) records every release. From
the release after 1.1.0 on, every breaking change, as [ENGINEERING.md](ENGINEERING.md) defines it,
needs a major version.

Coming from 1.x: 2.0.0 removes declarations, changes some behaviour, including the look of the HUD
(see [The accessible appearance](#the-accessible-appearance)), and changes what the package
requires. [Documentation/Migration-2.0.md](Documentation/Migration-2.0.md) shows how to move, with
a before and an after for each removed declaration, and the 2.0.0 section of the changelog lists
every breaking change. An app can replace what 1.3.0 retired while it is still on 1.3.0.

Coming from 1.0.x, read the changelog sections from 1.1.0 on as well. Of the changes of behaviour
before 2.0.0, these are the ones most likely to matter:

- Retry, Close and a tap outside the card work on iOS 18 and 26, where the buttons of the failure
  HUD did nothing;
- settings and states compare what they show, and a provider and a manager are equal only to
  themselves;
- a loading text or a success message of more than one line is centred by default;
- the default failure title reads "An error has occurred!";
- the HUD hides the content under it from assistive technology, as described above.

## Known issues

In the standard look, white text on gray at opacity 0.8 does not reach the contrast of 4.5:1, and
the loading view, at most 150 points wide, cuts its text at large accessibility text sizes. An app
that needs either keeps the default look, see
[The accessible appearance](#the-accessible-appearance).

A success or a failure hides after 2 seconds by default. With VoiceOver or Switch Control that can be
too short to reach Retry; the Accessibility section names the settings that give more time.

## The family

DMUnLoader is one of four packages that share their conventions:

- [DMAction](https://github.com/nikolay-dementiev/DMAction): composes completion-based actions
  with retries and fallbacks. The Retry button of DMUnLoader runs one.
- [DMCore](https://github.com/nikolay-dementiev/DMCore): the port through which the libraries
  record signposts for a performance tool such as Instruments.
- [DMVariableBlurView](https://github.com/nikolay-dementiev/DMVariableBlurView): a blur whose
  radius changes from row to row. DMUnLoader draws it behind its HUD.

## Contributing, security, licence

- [CONTRIBUTING.md](CONTRIBUTING.md): how to build, test and propose a change.
- [ENGINEERING.md](ENGINEERING.md): the compatibility and release policy, and what the package is
  made of.
- [SECURITY.md](SECURITY.md): how to report a vulnerability. Not in a public issue.
- DMUnLoader is available under the MIT License. See [LICENSE](LICENSE).
- The HUD window was inspired by [Custom HUDs in SwiftUI](https://www.fivestars.blog/articles/swiftui-hud/)
  and [How to layer multiple windows in SwiftUI](https://www.fivestars.blog/articles/swiftui-windows/).

[![FOSSA Status](https://app.fossa.com/api/projects/git%2Bgithub.com%2Fnikolay-dementiev%2FDMUnLoader.svg?type=large)](https://app.fossa.com/projects/git%2Bgithub.com%2Fnikolay-dementiev%2FDMUnLoader?ref=badge_large)

<sub><strong>Codecov Snapshot</strong></sub><br/>
<a href="https://codecov.io/gh/nikolay-dementiev/DMUnLoader">
  <img
    src="https://codecov.io/gh/nikolay-dementiev/DMUnLoader/graphs/icicle.svg"
    height="80"
    alt="Code coverage snapshot by file and module (Codecov tree graph)"
  />
</a>

![Visitors](https://api.visitorbadge.io/api/visitors?path=https%3A%2F%2Fgithub.com%2Fnikolay-dementiev%2FDMUnLoader)
