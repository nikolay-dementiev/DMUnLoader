# Moving to DMUnLoader 2.0

DMUnLoader 2.0.0 removes the declarations that version 1.3.0 marked as retired, and changes what
the sections below say. Every "after" for a declaration that 1.3.0 retired works in 1.3.0 too, so
you can move before you update. `CHANGELOG.md` lists every change under "Breaking changes".

The Swift blocks on this page that show 2.0.0 code are compiled by `Scripts/check-manifest.sh`
against the sources of the release, in Swift 6 and in Swift 5 language mode. A "before" block
shows 1.x code, whose declarations no longer exist, so it is plain text.

## The state description: `rawValue`

Removed: `DMLoadableType.rawValue`, `DMLoadableType.init?(rawValue:)`, the `RawRepresentable`
conformance of `DMLoadableType` and its `RawValue` type alias. The initializer always returned
`nil`, because a state holds a provider and actions that no text can restore, so the conformance
could not do what `RawRepresentable` means. Read `diagnosticDescription`, which returns the same
text: "Loading", "Error: `<error>`", "Success: `<message>`" or "None".

Before:

```text
import DMUnLoader
import SwiftUI

struct StateLabelBefore: View {
    let loading: DMLoadingManagerMain

    var body: some View {
        Text(verbatim: loading.loadableState.rawValue)
    }
}
```

After:

```swift
import DMUnLoader
import SwiftUI

struct StateLabelAfter: View {
    let loading: DMLoadingManagerMain

    var body: some View {
        Text(verbatim: loading.loadableState.diagnosticDescription)
    }
}
```

## The `Optional` helpers: `isSomeValue()` and `unwrapValue()`

Removed: both methods. Compare with `nil`, or use `if let`, `guard let` or `??`. `unwrapValue()`
returned `Any`, so it erased the type, and the error it threw was not public: unwrap with
`guard let` and throw an error of your own.

Before:

```text
import DMUnLoader

enum TitleError: Error {
    case missing
}

func hasTitleBefore(_ title: String?) -> Bool {
    title.isSomeValue()
}

func titleBefore(_ title: String?) throws -> String {
    guard let text = try title.unwrapValue() as? String else {
        throw TitleError.missing
    }
    return text
}
```

After:

```swift
enum TitleError: Error {
    case missing
}

func hasTitleAfter(_ title: String?) -> Bool {
    title != nil
}

func titleAfter(_ title: String?) throws -> String {
    guard let title else {
        throw TitleError.missing
    }
    return title
}
```

## `Hashable` on `EdgeInsets` and `CGSize`

Removed: the conformance of `EdgeInsets` to `Hashable`, and the one of `CGSize` that the library
declared for older systems. Each conformed a type of the system to a protocol of the system for
every app that imports DMUnLoader, and another module can declare the same conformance. For
`EdgeInsets` as a key of a set or a dictionary, use a type of your own that holds the values. A set
or a dictionary of sizes keeps working: every version that 2.0.0 supports provides the conformance
of `CGSize`.

Before:

```text
import DMUnLoader
import SwiftUI

func insetsBefore() -> Set<EdgeInsets> {
    [EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16)]
}

func sizesBefore() -> Set<CGSize> {
    [CGSize(width: 44, height: 44)]
}
```

After:

```swift
import SwiftUI

struct InsetsKey: Hashable {
    let top: CGFloat
    let leading: CGFloat
    let bottom: CGFloat
    let trailing: CGFloat

    init(_ insets: EdgeInsets) {
        top = insets.top
        leading = insets.leading
        bottom = insets.bottom
        trailing = insets.trailing
    }
}

func insetsAfter() -> Set<InsetsKey> {
    [InsetsKey(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))]
}

func sizesAfter() -> Set<CGSize> {
    [CGSize(width: 44, height: 44)]
}
```

## `NSError` as `DMError` and `LocalizedError`

Removed: the conformances of `NSError` to `LocalizedError` and to `DMError`. `DMError` refines
`LocalizedError`, so they went together. Every API that shows a failure takes `any Error`, so pass
the `NSError` itself. `DMError` is for the error types your own code declares. Where an `NSError`
goes into `DMAppError.generalError`, wrap it in an error type of your own that conforms to
`DMError`. The wrapper keeps the `NSError` in a property, so the original is `underlying`, not the
error you catch. When the failure is a resource or a network failure, `DMAppError.resourceError`
with `.error(_:)` and `DMAppError.network` with `.generalError(_:)` take any `Error` and need no
wrapper.

One change gives no compiler error. A dynamic cast such as `error as? any LocalizedError` or
`error as? any DMError` no longer succeeds for a plain `NSError`, for example one that a system
framework throws, so code that branches on such a cast now takes its other branch. Look for these
casts, and read `localizedDescription`, which every `Error` has, or the `NSError` itself.

Before:

```text
import DMUnLoader
import Foundation

@MainActor
func showBefore(on manager: DMLoadingManagerMain) {
    let error: any DMError = NSError(domain: "Example", code: 7)
    manager.showFailure(error, provider: DefaultDMLoadingViewProvider())
}

func appErrorBefore() -> DMAppError {
    .generalError(NSError(domain: "Example", code: 7))
}
```

After:

```swift
import DMUnLoader
import Foundation

struct WrappedError: DMError {
    let underlying: NSError

    var errorDescription: String? {
        underlying.localizedDescription
    }
}

@MainActor
func showAfter(on manager: DMLoadingManagerMain) {
    let error: any Error = NSError(domain: "Example", code: 7)
    manager.showFailure(error, provider: DefaultDMLoadingViewProvider())
}

func appErrorAfter() -> DMAppError {
    .generalError(WrappedError(underlying: NSError(domain: "Example", code: 7)))
}
```

## `foregroundStyle` with an optional style

Removed: `View.foregroundStyle(_:)` for an optional style. Apply a style only when you have one,
with `if let style` in a view builder, as the modifier below does. `style ?? .primary` is not the
same: it sets a style where the removed overload left the one that the view inherits.

Before:

```text
import DMUnLoader
import SwiftUI

struct TintedLabelBefore: View {
    let color: Color?

    var body: some View {
        Text("Label").foregroundStyle(color)
    }
}
```

After:

```swift
import SwiftUI

extension View {
    @ViewBuilder
    func foregroundStyleIfPresent<S: ShapeStyle>(_ style: S?) -> some View {
        if let style {
            foregroundStyle(style)
        } else {
            self
        }
    }
}

struct TintedLabelAfter: View {
    let color: Color?

    var body: some View {
        Text("Label").foregroundStyleIfPresent(color)
    }
}
```

## `loadingManagerSettings` of a view provider

Removed: the `loadingManagerSettings` requirement of `DMLoadingViewProvider`, its default
implementation, the `loadingManagerSettings` argument and property of
`DefaultDMLoadingViewProvider`, and the property of the type that `eraseToAnyViewProvider()`
returns. Nothing in the library ever acted on them: a success or a failure hides after the
delay in the settings of the loading manager that shows it, whatever provider it was shown with.
To have the settings take effect, give them to the manager with
`DMLoadingManagerMain(state:settings:)`. To keep what your app does today, drop the argument
instead.

Before:

```text
import DMUnLoader

@MainActor
func managerBefore() -> (DMLoadingManagerMain, DefaultDMLoadingViewProvider) {
    let settings = DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(5))
    let provider = DefaultDMLoadingViewProvider(loadingManagerSettings: settings)
    return (DMLoadingManagerMain(), provider)
}
```

After:

```swift
import DMUnLoader

@MainActor
func managerAfter() -> (DMLoadingManagerMain, DefaultDMLoadingViewProvider) {
    let settings = DMLoadingManagerDefaultSettings(autoHideDelay: .seconds(5))
    let manager = DMLoadingManagerMain(state: .none, settings: settings)
    return (manager, DefaultDMLoadingViewProvider())
}
```

## `DMRootLoadingView(content:)` and `DMAppDelegate`

Removed: both `DMRootLoadingView` initializers named `init(content:)`, the one for a manager type
of your own and the one for `DMLoadingManagerMain`, and with them `DMAppDelegate` and
`DMAppDelegateType`. The initializers created the loading manager and needed that app delegate;
without it SwiftUI stopped the app when the view appeared. Use `init(manager:content:)` with a
manager that your app owns. It needs no app delegate. Keep the manager alive outside the view, as
the `@StateObject` below does, and create it in a view that every window makes for itself, not in
the `App`: the removed initializers gave each window a manager of its own, and a manager that the
`App` holds is shared by all windows, so one `showLoading` would draw a HUD in each of them. A
manager type of your own is created the same way, with its own initializer in the `@StateObject`.

An app that keeps its HUD on the scene delegate names `DMSceneDelegateBase<YourManager>` as the
delegate class of the scene configuration in its own app delegate, as the README shows under
"SwiftUI with the scene delegate of DMUnLoader".

Before:

```text
import DMUnLoader
import SwiftUI

@main
struct BeforeApp: App {
    @UIApplicationDelegateAdaptor private var delegate: DMAppDelegateType

    var body: some Scene {
        WindowGroup {
            DMRootLoadingView { loadingManager in
                BeforeContent(loadingManager: loadingManager)
            }
        }
    }
}

struct BeforeContent: View {
    let loadingManager: DMLoadingManagerMain
    private let provider = DefaultDMLoadingViewProvider()

    var body: some View {
        Button("Show success") {
            loadingManager.showSuccess("Data loaded", provider: provider)
        }
    }
}
```

After:

```swift
import DMUnLoader
import SwiftUI

@main
struct AfterApp: App {
    var body: some Scene {
        WindowGroup {
            AfterRoot()
        }
    }
}

struct AfterRoot: View {
    @StateObject private var loadingManager = DMLoadingManagerMain()

    var body: some View {
        DMRootLoadingView(manager: loadingManager) { manager in
            AfterContent(loadingManager: manager)
        }
    }
}

struct AfterContent: View {
    let loadingManager: DMLoadingManagerMain
    private let provider = DefaultDMLoadingViewProvider()

    var body: some View {
        Button("Show success") {
            loadingManager.showSuccess("Data loaded", provider: provider)
        }
    }
}
```

## The helper of the UIKit integration

Changed: `DMSceneDelegateHelper` now supplies the loading manager as well as the root view
controller. It has an associated type `Manager`, which is `DMLoadingManagerMain` unless the helper
names another one, and the scene delegate creates no manager itself.

- Spell the requirement `makeUIKitRootViewHierarchy(loadingManager:)` and give it the manager type
  of the helper instead of a generic `LM`.
- Remove `@MainActor` from the conformance: both requirements are `@MainActor`.
- `DMSceneDelegateUIKit<Helper>` has one generic argument. Where you wrote
  `DMSceneDelegateUIKit<YourManager, Helper>`, add `makeLoadingManager()` to the helper, returning
  `YourManager`, and write `DMSceneDelegateUIKit<Helper>`.
- `DMSceneDelegateTypeUIKit<Helper>` stays, for a helper whose manager is `DMLoadingManagerMain`.

Before:

```text
import DMUnLoader
import UIKit

@MainActor
struct BeforeHelper {}

extension BeforeHelper: @MainActor DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarhy<LM: DMLoadingManager>(
        loadingManager: LM
    ) -> UIViewController {
        UIViewController()
    }
}

let delegateClass: AnyClass = DMSceneDelegateTypeUIKit<BeforeHelper>.self
```

After:

```swift
import DMUnLoader
import UIKit

struct AfterHelper: DMSceneDelegateHelper {
    static func makeUIKitRootViewHierarchy(loadingManager: DMLoadingManagerMain) -> UIViewController {
        UIViewController()
    }
}

@MainActor
func afterDelegateClass() -> AnyClass {
    DMSceneDelegateTypeUIKit<AfterHelper>.self
}
```

## The `init()` requirement of `DMLoadingManager`

Removed: the `init()` requirement. The library creates no manager of a type that it does not
know, so a manager of your own needs no initializer without arguments. A helper of the UIKit
integration returns it from `makeLoadingManager()`; code of yours that creates a manager through
the protocol, `LM()` in a generic function, takes the manager as a parameter instead.

Before:

```text
import DMUnLoader

@MainActor
func makeManager<LM: DMLoadingManager>(_ type: LM.Type) -> LM {
    LM()
}
```

After:

```swift
import DMUnLoader

@MainActor
func makeManager<LM: DMLoadingManager>(_ make: () -> LM) -> LM {
    make()
}
```

## The text of `invalidResponseType`

Not a retirement: `DMAppError.NetworkError.invalidResponseType(_:)` now has the error text
"Invalid response type received.". In 1.x the text went on with the debug description of the
`URLResponse`, an object address and the URL, and the error view showed it to the person using the
app. The case and its value are unchanged: where you need the response, for a log for example, read
it from the case.

## `ProgressIndicatorProperties.style`

Removed: the `style` property. It was always `CircularProgressViewStyle()` and could not be
changed; for another indicator, return your own view from
`DMLoadingViewProvider.getLoadingView()`. Where you need the style, write `.circular`.

Before:

```text
import DMUnLoader
import SwiftUI

struct IndicatorBefore: View {
    let properties = ProgressIndicatorProperties(size: .small, tintColor: .green)

    var body: some View {
        ProgressView()
            .progressViewStyle(properties.style)
            .controlSize(properties.size)
    }
}
```

After:

```swift
import DMUnLoader
import SwiftUI

struct IndicatorAfter: View {
    let properties = ProgressIndicatorProperties(size: .small, tintColor: .green)

    var body: some View {
        ProgressView()
            .progressViewStyle(.circular)
            .controlSize(properties.size)
    }
}
```

## `AnyDMLoadingViewProviderTypeErasurer`: name it through the alias

Not retired, and nothing to migrate if you already name the type `AnyDMLoadingViewProvider`. The
generic type behind the alias is an implementation detail, and a later major version may replace
it. Name the alias, not the generic type, so that a replacement does not reach your code.

Before:

```swift
import DMUnLoader
import SwiftUI

@MainActor
func providerBefore() -> AnyDMLoadingViewProviderTypeErasurer<AnyView, AnyView, AnyView> {
    DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
}
```

After:

```swift
import DMUnLoader

@MainActor
func providerAfter() -> AnyDMLoadingViewProvider {
    DefaultDMLoadingViewProvider().eraseToAnyViewProvider()
}
```

## The look of the HUD

Not a retirement: 2.0.0 makes `DMHUDAppearance.accessible` the default look of the HUD. In 1.x the
default was `.standard`, white text on a gray card, which does not reach a contrast of 4.5:1.

A provider that names no look now gets an opaque card in the secondary background colour of the
system, with the library's views in the colours of the system. A card taller than the screen
scrolls, and Close and Retry stand one above the other at accessibility text sizes. With the
settings of the new look, the loading text wraps and shows in full at every text size.

Check what your app chose itself, because it was chosen for the gray card:

- Views of your own, and colours that your settings name, stay as they are. White or yellow text
  is hard to read on the new card in light mode. Remove the colour to take the default, choose one
  that reads on the card, or ask for `.standard`.
- Loading settings of your own keep their `lineLimit`, 3 unless you say otherwise. Pass
  `lineLimit: nil` to `ProgressTextProperties` so that a long text shows in full.
- The loading view of the new look does not read `frameGeometrySize`: it is as wide as its content
  needs, up to the width the card leaves it, and as tall as its text needs. Its
  `loadingContainerBackgroundColor` lies behind the text and the indicator only. `.standard` reads
  the size as before.
- A provider that wraps another one returns the `hudAppearance` of the one it wraps, or the HUD
  takes the default look around views that were set up for another one.
- A library view that you take from a provider and draw yourself, outside the HUD, takes the
  layout of that provider's look.

The settings types default to the colours of the new look:

| Colour | 1.x | 2.0.0 |
|---|---|---|
| `ProgressTextProperties.foregroundColor` | `.white` | the label colour of the system |
| `ProgressIndicatorProperties.tintColor` | `.white` | the label colour of the system |
| `ErrorTextSettings.foregroundColor` | `.white` | the label colour of the system |
| `ErrorImageSettings.foregroundColor` | `.red` | a red that follows light and dark mode |
| `SuccessTextProperties.foregroundColor` | `.white` | the label colour of the system |
| `SuccessImageProperties.foregroundColor` | `.green` | a green that follows light and dark mode |
| The buttons of `ActionButtonSettings(text:)` | white | the label colour of the system |

To keep the look of 1.x, ask for `.standard`. This code works in 1.3.0 too:

```swift
import DMUnLoader

@MainActor
func providerWithTheLookOfOnePointX() -> DefaultDMLoadingViewProvider {
    DefaultDMLoadingViewProvider(appearance: .standard)
}

final class ProviderOfYourOwnWithThatLook: DMLoadingViewProvider {
    var hudAppearance: DMHUDAppearance { .standard }
}
```

Settings of your own take their default colours from the settings types, in either look. In
`.standard`, give them `.white` where 1.x showed white. A button with a text of your own gets the
white style of 1.x from the settings of that look, as below. The settings initializer of
`DefaultDMLoadingViewProvider` takes the look as its `appearance`, so that the views you give no
settings keep it:

```swift
import DMUnLoader
import SwiftUI

@MainActor
func providerWithYourSuccessColoursInThatLook() -> DefaultDMLoadingViewProvider {
    DefaultDMLoadingViewProvider(
        successViewSettings: DMSuccessDefaultViewSettings(
            successImageProperties: SuccessImageProperties(foregroundColor: .mint),
            successTextProperties: SuccessTextProperties(foregroundColor: .white)
        ),
        appearance: .standard
    )
}

@MainActor
func closeButtonWithTheStyleOfOnePointX(text: String) -> ActionButtonSettings {
    let standard = DefaultDMLoadingViewProvider(appearance: .standard).errorViewSettings
    return ActionButtonSettings(text: text, styleFactory: standard.actionButtonCloseSettings.styleFactory)
}
```

## The DMVariableBlurView requirement

Not a retirement: 2.0.0 asks for a newer major version of
[DMVariableBlurView](https://github.com/nikolay-dementiev/DMVariableBlurView), the library behind
the default backdrop of the HUD. The Swift package of DMUnLoader 1.3.0 requires it `from: "1.1.0"`,
and 2.0.0 requires it `from: "2.0.0"`.

An app that lists only DMUnLoader changes nothing: Swift Package Manager picks DMVariableBlurView
2.0 by itself.

An app or a package that also lists DMVariableBlurView in its own manifest, for example to import
it itself (DMUnLoader does not re-export it), has to allow 2.0. A requirement that ends below 2.0,
such as `from: "1.1.0"`, `.upToNextMinor(from: "1.1.0")` or `exact: "1.1.0"`, leaves no version
that satisfies both it and DMUnLoader 2.0.0, and Swift Package Manager reports that it cannot
resolve. Change it to `from: "2.0.0"`, or remove the line if you do not import the library yourself.

What a host of DMUnLoader sees. The default backdrop, `.variableBlur`, looks and behaves as before,
with one exception. When the system rebuilds the effect behind the HUD, for example on a change
between light and dark appearance, and refuses to take the variable blur back, the HUD now shows
the regular blur of the system with its tint. Before, the blur could stay without its tint. The
failure reaches `onBackdropFailure` once, as `effectUnavailable`, as before. No code path of the
HUD reaches the first two changes of the list below on current systems: the HUD puts no filter of
its own on the blur, never turns on the Reduce Transparency option of the blur (under that setting
the HUD removes the blur itself), and never changes the values of the blur.

If you use DMVariableBlurView yourself, three of its behaviours change in 2.0. The changelog of the
library, section 2.0.0, has the full text.

- The view finds its own filter on the backdrop by identity. When the backdrop carries another
  filter in the place of the one the view installed, put there by your code or by a later system,
  the view counts the effect as rebuilt and, while it shows the variable blur, installs its blur
  again at the next layout pass, and the other filter is gone. In 1.1.0 the view asked any single
  filter for its radius and mask, and a filter without those keys raised an exception that Swift
  cannot catch and ended the app. If you put your own filter on the backdrop layer of the view,
  move it to a view of your own.
- A SwiftUI update is applied as one request. When one update turns the Reduce Transparency option
  off and changes the values together, the view shows the new values under the new option once. It
  no longer installs the previous values first, so a failure of the values that the update replaced
  no longer reaches your handler. Nothing to change, unless your handler counted on that failure.
- A layout pass that cannot install the blur again leaves the regular blur of the system with its
  tint, as for every other failure, and reports it once. Before, the view could keep the standard
  filters without the tint. Nothing to change.

The UIKit view also has a new initializer that takes a failure handler.

## The minimum is iOS 18

Not a retirement. 2.0.0 requires iOS 18.0 or later, one major version more than 1.x. An app with
a lower deployment target raises it to 18.0 to take 2.0.0, or stays on 1.x.

## DMCore and DMAction

Not a retirement. 2.0.0 requires one new package,
[DMCore](https://github.com/nikolay-dementiev/DMCore) `from: "1.0.0"`, through which the library
records signposts. Swift Package Manager adds it by itself, and no public declaration of
DMUnLoader names its types, so there is nothing to change.

2.0.0 also accepts [DMAction](https://github.com/nikolay-dementiev/DMAction) from 1.1.0 up to,
but not including, 3.0.0, where 1.3.0 required it `from: "1.1.0"`. An app that lists DMAction in
its own manifest keeps its line, and one that lists only DMUnLoader changes nothing.

## Installation: Swift Package Manager only

2.0.0 has no podspec. 1.1.0 is the last release published to the CocoaPods trunk, and the tag 1.1.0
keeps its podspec. To move on from the pod, remove `pod 'DMUnLoader'` from the `Podfile`, run
`pod install`, and add the Swift package as `README.md`, "Installation", shows. Requirements that
the `Podfile` has only for this library, such as DMAction or DMVariableBlurView, go with it.

## What stays

`DMError`, `DMAppError`, `DMAppError.ResourceError` and `DMAppError.NetworkError` stay in 2.0.0.
This page retires nothing else.
