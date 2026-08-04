<img src="https://github.com/cocoa-xu/kimino/raw/main/assets/repository-open-graph.png" alt="Logo">

## Screenshot
![screenshot](assets/kimino.jpg)

![kimino-settings](assets/kimino-settings.png)

## Development

Kimino uses [XcodeGen](https://github.com/yonaskolb/XcodeGen) to generate its Xcode project:

```sh
xcodegen generate
xcodebuild -project kimino.xcodeproj -scheme kimino test
```

Kimino resolves [FlowingDayUI](https://github.com/cocoa-xu/flowing-day-ui) 1.1.0
through Swift Package Manager. Copy `.kimino-signing.example.xcconfig` to
`.kimino-signing.local.xcconfig` to select a local development team. The local
file is ignored by Git.
