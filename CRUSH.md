# gask-desktop Development Guide

## Build & Test Commands
- Build: Open in Xcode and use Cmd+B or `xcodebuild -scheme gask build`
- Run tests: Open in Xcode and use Cmd+U or `xcodebuild -scheme gask test`
- Run single test: In Xcode, click the diamond next to the test method
- Clean: `xcodebuild -scheme gask clean`

## Code Style Guidelines
- **Language**: Swift 5.9+, SwiftUI for UI
- **File headers**: Include standard Xcode header with filename, project name, creator, date
- **Imports**: Group system imports first (SwiftUI, CoreData), then third-party if any
- **Naming**: 
  - Types: PascalCase (ContentView, TaskRowView)
  - Properties/methods: camelCase (isCompleted, toggleTimer)
  - Private members: prefix with underscore in @State vars
- **SwiftUI patterns**:
  - Use @State for local view state, @Environment for shared context
  - Extract reusable views into separate structs
  - Use ViewBuilder for conditional modifiers
- **Error handling**: Use do-catch blocks, print errors with context
- **Formatting**: 4-space indentation, opening braces on same line
- **Testing**: Uses Swift Testing framework with @Test macro and #expect assertions
- **Core Data**: Access through PersistenceController.shared