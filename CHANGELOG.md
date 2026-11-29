# Changelog

All notable changes to DMUnLoader are recorded in this file. The format follows Keep a
Changelog 1.1.0, and versions follow Semantic Versioning 2.0.0.

## [2.0.0] - 2026-11-29

### Breaking changes

`Documentation/Migration-2.0.md` shows the replacement for each removed declaration.

- The default look of the HUD is `DMHUDAppearance.accessible`; it was `.standard`. A provider that
  names no look gets an opaque card with the library's views in the colours of the system, which
  follow light and dark mode, a card that scrolls when it is taller than the screen, and Close and
  Retry one above the other at accessibility text sizes. With the settings of that look, the
  loading text wraps and shows in full; loading settings of your own keep their `lineLimit`, 3
  unless you pass `nil`. The loading view of that look does not read `frameGeometrySize`, and its
  `loadingContainerBackgroundColor` lies behind the text and the indicator only. Views of your
  own, and colours that your settings name, stay as they are and now sit on that card, so check
  that they read on it. A library view that you take from a provider and draw yourself, outside
  the HUD, takes the layout of that provider's look. To keep the look of 1.x, pass `.standard` to
  `DefaultDMLoadingViewProvider(appearance:)` or return it from `hudAppearance`.
- The settings types default to the colours of that look. `ProgressTextProperties.foregroundColor`,
  `ProgressIndicatorProperties.tintColor`, `ErrorTextSettings.foregroundColor`,
  `SuccessTextProperties.foregroundColor` and the buttons of `ActionButtonSettings(text:)` use the
  label colour of the system instead of white; `ErrorImageSettings.foregroundColor` is a red and
  `SuccessImageProperties.foregroundColor` a green that follow light and dark mode, instead of
  `.red` and `.green`. This holds for `DMProgressViewDefaultSettings`, `DMErrorDefaultViewSettings`
  and `DMSuccessDefaultViewSettings` too. Settings of your own that are shown in `.standard` need
  the colours you want them to have.
- Removed: `DMLoadableType.rawValue`, `DMLoadableType.init?(rawValue:)`, the `RawRepresentable`
  conformance of `DMLoadableType` and its `RawValue` type alias. Read `diagnosticDescription`.
- Removed: `Optional.isSomeValue()` and `Optional.unwrapValue()`. Compare with `nil`, or use
  `if let`, `guard let` or `??`.
- Removed: the conformance of `EdgeInsets` to `Hashable`. For a key of a set or a dictionary, use
  a type of your own that holds the values. The conformance of `CGSize` that the library declared
  for older systems goes too: every version that the package supports provides its own.
- Removed: the conformances of `NSError` to `DMError` and `LocalizedError`. Pass an `NSError` as
  it is where an API takes `any Error`; for `DMAppError.generalError`, wrap it in an error type of
  your own that conforms to `DMError`. A dynamic cast of a plain `NSError` to `LocalizedError` or
  `DMError` no longer succeeds, with no compiler error to point at it.
- Removed: `View.foregroundStyle(_:)` for an optional style. Apply a style only when you have one,
  with `if let style` in a view builder.
- Removed: the `loadingManagerSettings` requirement of `DMLoadingViewProvider`, its default
  implementation, and the argument and property of that name of `DefaultDMLoadingViewProvider` and
  of the erased provider. The library never read them. Give the settings to the loading manager,
  `DMLoadingManagerMain(state:settings:)`.
- Removed: `ProgressIndicatorProperties.style`. The indicator is always circular; where you need
  the style, write `.circular`.
- Removed: both `DMRootLoadingView` initializers named `init(content:)`, and `DMAppDelegate` and
  `DMAppDelegateType`, which served them. Give `DMRootLoadingView(manager:content:)` a manager
  that your app owns. An app that keeps its HUD on the scene delegate names
  `DMSceneDelegateBase` in its own app delegate.
- Changed: `DMSceneDelegateHelper` has an associated type `Manager`, `DMLoadingManagerMain` unless
  the helper names another one, and supplies the manager of a scene with `makeLoadingManager()`,
  which has a default for `DMLoadingManagerMain`. Its requirement is spelled
  `makeUIKitRootViewHierarchy(loadingManager:)` and receives a `Manager`; both requirements are
  `@MainActor`. `DMSceneDelegateUIKit` takes the helper as its only generic argument.
- Removed: the `init()` requirement of `DMLoadingManager`. A manager of your own needs no
  initializer without arguments.
- The Swift package requires [DMCore](https://github.com/nikolay-dementiev/DMCore)
  `from: "1.0.0"`, a new dependency: the small package through which the libraries of the family
  record signposts. The public API names none of its types. Swift Package Manager adds it by
  itself.
- The Swift package accepts DMAction from 1.1.0 up to, but not including, 3.0.0; it was
  `from: "1.1.0"`. DMUnLoader builds against both major versions.
- Removed: the podspec. 1.1.0 stays the last release published to the CocoaPods trunk, and the tag
  1.1.0 keeps its podspec. This release and later ones come through Swift Package Manager only: an
  app that installs the pod stays at 1.1.0 until it moves to the Swift package.
- The Swift package requires DMVariableBlurView `from: "2.0.0"`; it was `from: "1.1.0"`. An app
  or a package that lists DMVariableBlurView in its own manifest with a requirement that ends
  below 2.0, such as `from: "1.1.0"`, cannot resolve together with this release. Move that
  requirement to `from: "2.0.0"`, or remove it if the code does not import the library itself.
  An app that lists only DMUnLoader changes nothing. `Documentation/Migration-2.0.md` has the
  details.
- When the system rebuilds the effect behind the HUD, for example on a change between light and
  dark appearance, and the variable blur cannot be put back, the HUD shows the regular blur of the
  system with its tint and reports `effectUnavailable` once, as before. Before, the blur could stay
  without its tint. This shows only where the system refuses the blur; where it accepts it,
  nothing changes on the screen.
- When the HUD goes, VoiceOver returns to the element it was on only if a person can still reach
  that element: it is in a window, and neither it, nor a view above it, nor its window is hidden.
  If your app hid that element, or the screen around it, while the HUD was up, VoiceOver now
  starts at the first element of the screen. Before, it was told to focus the hidden element.
- When a manager takes over a HUD that is on the screen and brings another `hudWindowLevel`, the
  windows that VoiceOver can reach follow the new level, worked out again at that moment. A
  window of your app that the new level puts under the HUD is now hidden from VoiceOver, and one
  that the new level puts above the HUD is now reachable. Before, both stayed as the first level
  had left them. This shows only where an app replaces the manager of a shown HUD with one that
  has another level.
- The error text of `DMAppError.NetworkError.invalidResponseType` is "Invalid response type
  received." and no longer ends with the debug description of the `URLResponse`, which put an
  object address and a URL on the screen. The response is still the value of the case.

### Added

- Signposts for a performance tool such as Instruments, in the subsystem `DMUnLoader`, category
  `hud`: the states the HUD shows, the interval of its window, the scenes it joins and leaves, the
  auto-hide and the backdrop failures handed to the app. A message holds names of the library and
  numbers only. `README.md`, "Signposts", lists them.
- The settings initializer of `DefaultDMLoadingViewProvider` takes an `appearance`, `.accessible`
  by default: the look of the HUD, and the settings of every view that is given none. A call stays
  as it was; code that names this initializer as a value adds the `appearance:` label.

### Changed

- The minimum is iOS 18.0; it was iOS 17.0, and 1.3.0 is the last version for iOS 17. CI runs the
  tests of the package and of the example app on iOS 18.6, the oldest runtime they run on.

## [1.3.0] - 2026-11-14

### Added

- `DMLoadableType.diagnosticDescription`: the text that describes a state for logs, "Loading",
  "Error: `<error>`", "Success: `<message>`" or "None". It is the text that `rawValue` returns.

### Fixed

- The loading HUD exposes itself to assistive technology as one accessibility element named by its
  text, or by the default loading text ("Loading..." in English) when the text is empty or only
  whitespace, with the trait that says its content changes. It was two elements, the text and a
  progress indicator without a name, and an empty text left only the indicator without a name.
  Nothing changes on the screen.

### Deprecated

Nothing is removed in 1.x and nothing warns at build time. Each item below is removed in 2.0.0,
and the replacement it names works now. `Documentation/Migration-2.0.md` shows a before and an
after for each.

- `DMLoadableType.rawValue`, `DMLoadableType.init?(rawValue:)`, the `RawRepresentable`
  conformance of `DMLoadableType` and its `RawValue` type alias. The initializer always returns
  `nil`, so the conformance cannot do what `RawRepresentable` means. Read
  `diagnosticDescription`, which returns the same text.
- `Optional.isSomeValue()` and `Optional.unwrapValue()`. Compare with `nil`, or use `if let`,
  `guard let` or `??`.
- The conformances of `EdgeInsets` and `CGSize` to `Hashable`. Each conforms a type of the
  system to a protocol of the system for every app that imports DMUnLoader, and iOS 18 and later
  provide the one of `CGSize`. Use a key type of your own.
- The conformances of `NSError` to `LocalizedError` and to `DMError`. Every API that shows a
  failure takes `any Error`, so pass the `NSError` itself.
- `View.foregroundStyle(_:)` for an optional style. Apply a style with `if let` in a view builder.
- The `loadingManagerSettings` requirement of `DMLoadingViewProvider`, its default
  implementation, the argument and property of `DefaultDMLoadingViewProvider`, and the property
  of the type that `eraseToAnyViewProvider()` returns. Nothing in the library has ever acted on
  them. Give the settings to the loading manager, `DMLoadingManagerMain(state:settings:)`.
- Both `DMRootLoadingView` initializers named `init(content:)`. Use `init(manager:content:)` with
  a manager that your app owns.
- `ProgressIndicatorProperties.style`, which is always `CircularProgressViewStyle()`. Write
  `.circular`.

## [1.2.0] - 2026-10-30

### Added

- `DMHUDAppearance`: how the HUD looks, with `.standard`, the look of every release so far and
  the default everywhere, and `.accessible`, an opt-in. `.accessible` draws an opaque card in the
  colours of the system and the text, the progress indicator and the buttons in the label colour
  of the system, every text at a contrast of 4.5:1 or more and every icon, indicator and outline
  at 3:1 or more, in light and in dark mode; the loading text wraps at the width of the screen and
  shows in full at every text size, a card taller than the screen scrolls, and Close and Retry
  stand one above the other at accessibility text sizes.
- `DefaultDMLoadingViewProvider(appearance:)` and `DefaultDMLoadingViewProvider.hudAppearance`:
  the provider of the library's views in a look of the HUD. The existing initializer gives
  `.standard`.
- `DMLoadingViewProvider.hudAppearance`, a requirement with the default `.standard`, so a provider
  written before it keeps its look and a provider of your own can return `.accessible` to get the
  accessible card around its views, and the library's views in the accessible colours when it leaves
  them to the library: the default settings of the three library views follow the look, and for
  `.standard` they are the settings of every release so far.
  `AnyDMLoadingViewProviderTypeErasurer.hudAppearance` forwards it.
- `DMHUDBackdropFailure`: why the backdrop of the HUD could not draw the variable blur,
  `effectUnavailable`, `maskCreationFailed` or `invalidConfiguration`. A new case arrives only in a
  major version.
- `DMLoadingManagerSettings.onBackdropFailure`, a requirement with the default `nil`, and its member
  and initializer `init(autoHideDelay:hudDismissal:hudWindowLevel:backdrop:onBackdropFailure:)` in
  `DMLoadingManagerDefaultSettings`: a handler that is told, on the main actor, when the variable blur
  could not be drawn and the plain blur shows instead, once for each failure that DMVariableBlurView
  reports, which is once for each appearance of a HUD on a device that cannot draw it. The HUD does
  not change because of it. With a handler set DMVariableBlurView writes no line to the log for the
  failure; settings that set none behave as before.
- `DMObservableLoadingManager`: a main-actor `@Observable` view of a `DMLoadingManagerMain` for an app
  that keeps its state with Observation (`@State`, the environment). It holds the manager, shows
  its `loadableState` as a property that Observation tracks and that cannot be set from outside, and
  forwards `showLoading(provider:)`, `showSuccess(_:provider:)`, `showFailure(_:provider:onRetry:)`
  and `hide()` to it. The manager stays the one owner of the state, `DMLoadingManager:
  ObservableObject` and `$loadableState` are unchanged, and `manager` is the manager to give to
  `DMRootLoadingView(manager:content:)`. Observation is not synchronisation and not a lossless stream of
  events, which the README says with what was measured, UIKit included.

### Changed

- Documentation only: `DMLoadingManager.hide()` states its contract. A conforming manager resets
  its state to `.none` in the call. When a tap or the escape gesture hides the HUD, the HUD reads
  the state back after the call and treats a manager that keeps its state as not hidden. No
  behaviour changes.

## [1.1.0] - 2026-10-04

### Added

- `DMRootLoadingView(manager:content:)` shows the HUD of a loading manager that the app owns over
  the scene of the view, with no app delegate of the library. The released `DMRootLoadingView(content:)`
  stops the app when its view appears unless the app has `DMAppDelegate`, or a scene configuration
  that names the library's scene delegate; this initializer needs neither.
- `DMLoadingManagerDefaultSettings` is public and `Sendable`, with one initializer whose
  arguments default to the released values.
- Three settings of a loading manager, each defaulting to the released behaviour, so a settings
  type that does not implement them keeps it: `hudDismissal` (`DMHUDDismissalRules`,
  `DMHUDDismissal`, `DMHUDAutoHide`: how a success, a failure without Retry and a failure with
  Retry leave the screen), `hudWindowLevel` (the level of the HUD window) and `backdrop`
  (`DMHUDBackdrop`: `.variableBlur`, the default, `.dim(_:)`, `.material(_:)` and `.clear`).
- `showFailure(_:provider:)` on every loading manager: a failure without Retry.
- Accessibility. While a HUD is shown, the windows of its scene at its window's level or below
  that are open when it appears are hidden from assistive technology. When the HUD appears or
  shows another state, VoiceOver is told that the screen changed; when it goes, VoiceOver returns
  to the element it was on, if that element is still on the screen. The escape gesture hides a
  success or a failure as a tap outside the card does. Reduce Motion keeps the card and a pressed
  button still; Reduce Transparency draws the dim without a blur or a material, and an opaque
  card.
- The default texts come from a string catalog, English only in this version, and follow the
  language of the app. A text the app sets is shown as written, unless it equals an English
  default: then it counts as that default and follows the catalog.
- Documentation for every public symbol, and a documentation catalog.

### Fixed

- Retry, Close and a tap outside the card work on every supported version of iOS. On iOS 18
  and 26 the buttons of the failure HUD did nothing: the HUD window guessed from the view a
  touch landed on whether to take it. It now takes touches while a HUD is shown and lets every
  touch through while none is, decided from the state of the loading manager.
- The auto-hide of a success or a failure is cancelled when the state is replaced, and a hide that
  was already on its way is ignored. The library's own scheduler never delivers a cancelled hide,
  so an app sees no change.
- One HUD window per scene. The window is reused for a new loading manager, so the replaced
  manager is released. It is removed when the loading manager of the scene delegate is set to
  `nil` and when the scene disconnects, and created when a manager was set before the scene
  connected. The UIKit integration no longer creates two HUD windows.
- A second appearance of the HUD view no longer reverses its fade. No route of the library
  makes that view appear twice today; the fix guards a later change.
- A change of content inside one phase is announced to assistive technology. A failure replaced by
  another failure, a success by another success, or a manager that takes over in the same phase now
  tells VoiceOver what changed; before, the card changed and nothing was announced.
- A tap with no HUD shown dismisses nothing. The escape gesture reports whether the HUD went, so a
  manager whose hide keeps its state no longer makes the escape report a hide that did not happen.
- The package can be added by version. The manifest of 1.0.x required a lint plugin and its two
  sibling packages by branch, and Swift Package Manager refuses a version requirement on a
  package that does that; the lint plugin also ran in every app's build. DMAction and
  DMVariableBlurView are required from 1.1.0, and the libraries that only the tests use are
  not fetched for an app.
- A loading manager and a view provider are equal only to themselves. Both compared hash
  values, so two different providers could be equal.
- The alignment settings of the loading text and of the success text are applied.
- The default failure title reads "An error has occurred!". It read "An error has occured!".
- A tap anywhere inside the capsule of Close or Retry presses the button. Only the title and
  the outline took a tap, and a tap beside the title fell through to the card, which hides a
  failure by default.
- The pod no longer makes the apps that use it link XCTest.
- The README and the doc comments say that the auto-hide delay belongs to the loading manager's
  settings. The README of 1.0.x set it in the view provider, which never had an effect.
- A tap while a HUD fades in reaches the clear layer that takes the taps outside the card, as a tap
  after the fade does: the layer is there from the moment the HUD is shown.

### Changed

Behaviour changes. None of them removes a declaration; each one is pinned by a test.

- Building needs the Swift 6.2 compiler, which is Xcode 26.0 or later. The sources already
  needed it; the manifest now declares Swift tools 6.2. The pod declares the Swift 5.0 and 6.0
  language modes.
- Settings and states compare what they show, where twelve equality operators compared hash
  values. A view that animates on the state animates a change it missed before, such as a
  failure shown again with a retry action.
- A loading text or a success message of more than one line is centred with the default
  settings. It was aligned to the leading edge.
- While a HUD is shown, the content under it is hidden from assistive technology, and so from
  the UI tests of the app.
- VoiceOver does not read the default images of the success and the failure HUD. An image the
  app supplies keeps the accessibility it was given.

### Deprecated

- The CocoaPods channel. Version 1.1.0 is the last release published to the CocoaPods trunk. The
  trunk is planned to become read-only two years after the CocoaPods announcement of 30 November
  2024, so later releases come through Swift Package Manager.

### Removed

- The example that resolves the package through both CocoaPods and Swift Package Manager. It
  remains at the tag 1.0.3, where its CocoaPods install helper deletes the whole DerivedData
  folder of Xcode, the build data of every project on the machine. `Examples/DMUnLoaderExample`
  is the example now.
- The Bitrise and Codemagic configurations. GitHub Actions is the only CI service.

### Known issues

- The default card of the HUD, white text on gray at opacity 0.8, does not reach the contrast of
  4.5:1; an app that needs it sets its own colours through the settings types, or supplies its
  own views through `DMLoadingViewProvider`.
- At large accessibility text sizes the default loading view, at most 150 points wide, cuts its
  text; an app that needs those sizes gives `DMProgressViewDefaultSettings` a larger
  `frameGeometrySize`, or supplies its own loading view.

## [1.0.3] - 2025-12-29

- A new main image in the README. No change in the library.

## [1.0.2] - 2025-12-28

- The version of the podspec and an action of a workflow. No change in the library.

## [1.0.1] - 2025-12-28

- Badges, icons and the link to the example project in the README. No change in the library.

## [1.0.0] - 2025-12-27

- First release: loading, success and failure states shown one at a time in a window of their
  own, for SwiftUI and UIKit, with default views and views of the app's own through
  `DMLoadingViewProvider`.

[Unreleased]: https://github.com/nikolay-dementiev/DMUnLoader/compare/2.0.0...HEAD
[2.0.0]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.3.0...2.0.0
[1.3.0]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.2.0...1.3.0
[1.2.0]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.1.0...1.2.0
[1.1.0]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.0.3...1.1.0
[1.0.3]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.0.2...1.0.3
[1.0.2]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.0.1...1.0.2
[1.0.1]: https://github.com/nikolay-dementiev/DMUnLoader/compare/1.0.0...1.0.1
[1.0.0]: https://github.com/nikolay-dementiev/DMUnLoader/tree/1.0.0
