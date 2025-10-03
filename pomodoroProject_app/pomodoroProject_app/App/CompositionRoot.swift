import Foundation

struct AppContainer {
    let timerService: TimerService
    let timerVM: TimerViewModel
    let store: FocusStore
}

enum CompositionRoot {
    static func makeContainer() -> AppContainer {
        let timerService = TimerService()
        let store = FocusStore()
        let timerVM = TimerViewModel(timer: timerService, store: store)   // if your VM takes `store`
        return AppContainer(timerService: timerService, timerVM: timerVM, store: store)
    }
}
