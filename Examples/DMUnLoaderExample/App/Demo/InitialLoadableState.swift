import DMUnLoader

extension LaunchOptions.InitialState {
    /// The state a manager starts in when the launch names one, shown with the view provider
    /// that the demo screen uses, so `--host-texts`, `--host-image` and `--appearance` apply to it.
    @MainActor
    var loadableType: DMLoadableType {
        let provider = DemoProvider.make(
            hostTexts: LaunchOptions.current.usesHostTexts,
            hostImage: LaunchOptions.current.usesHostImage,
            appearance: LaunchOptions.current.usesStandardAppearance ? .standard : .accessible
        ).eraseToAnyViewProvider()
        switch self {
        case .loading:
            return .loading(provider: provider)
        case .success:
            return .success("Loaded", provider: provider)
        case .failure:
            return .failure(error: DemoError.serverDidNotAnswer, provider: provider)
        }
    }
}
