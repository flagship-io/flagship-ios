//
//  WingifyInitCoordinator.swift
//  Flagship
//

import Foundation
@_spi(FlagshipWingify) import Flagship
import Wingify_FME

enum WingifyInitCoordinator {
    private static let queue = DispatchQueue(label: "com.flagship.wingify.init", attributes: .concurrent)
    private static var _isReady = false
    private static var _isConfigured = false
    /// Set when the latest initialization attempt has failed. `fetchFlags`, exposure, and events
    /// return immediately instead of waiting for the readiness timeout. Cleared by the next attempt.
    private static var _initializationFailed = false
    private static var pendingCompletions: [ReadyGate] = []
    /// Callers of `initialize` waiting on the one in-flight `WingifyFme.initialize`.
    /// A second call must not start another init: Wingify reports that as success while the first init is still running.
    private static var initializeCompletions: [(Bool) -> Void] = []
    private static var isInitializing = false
    /// Bumped by `reset` so a callback from a cancelled init cannot mark the engine ready.
    private static var generation = 0

    /// True when `start` was called with a non-nil `WingifyInitOptions`.
    static var isConfigured: Bool {
        queue.sync { _isConfigured }
    }

    static var isReady: Bool {
        queue.sync { _isReady }
    }

    private static var isInitializationFailed: Bool {
        queue.sync { _initializationFailed }
    }

    static func initialize(options: WingifyInitOptions, completion: @escaping (Bool) -> Void) {
        queue.async(flags: .barrier) {
            startInitialization(options: options, completion: completion)
        }
    }

    /// Called on `queue` while holding the barrier.
    private static func startInitialization(options: WingifyInitOptions, completion: @escaping (Bool) -> Void) {
        _isConfigured = true
        _initializationFailed = false

        if _isReady {
            DispatchQueue.main.async { completion(true) }
            return
        }

        initializeCompletions.append(completion)
        guard !isInitializing else { return }

        isInitializing = true
        let capturedGeneration = generation
        WingifyFme.initialize(options: options) { result in
            handleInitializationResult(result, generation: capturedGeneration)
        }
    }

    private static func handleInitializationResult(_ result: Result<String, Error>, generation capturedGeneration: Int) {
        queue.async(flags: .barrier) {
            guard capturedGeneration == generation, isInitializing else { return }

            switch result {
            case .success:
                finishInitialization(success: true)
            case .failure(let error):
                FlagshipLogManager.Log(
                    level: .ERROR,
                    tag: .INITIALIZATION,
                    messageToDisplay: FSLogMessage.MESSAGE("Wingify initialization failed: \(error.localizedDescription)")
                )
                finishInitialization(success: false)
            }
        }
    }

    /// Called on `queue` while holding the barrier. Delivers every joined caller once.
    private static func finishInitialization(success: Bool) {
        isInitializing = false
        _initializationFailed = !success
        let readyWaiters = pendingCompletions
        pendingCompletions.removeAll()
        if success {
            _isReady = true
        }
        let completions = initializeCompletions
        initializeCompletions.removeAll()
        deliver(readyWaiters: readyWaiters, completions: completions, success: success)
    }

    static func waitUntilReady(timeout: TimeInterval = 10, completion: @escaping (Bool) -> Void) {
        if isReady {
            completion(true)
            return
        }

        if !isConfigured || isInitializationFailed {
            completion(false)
            return
        }

        let gate = ReadyGate(completion)
        queue.async(flags: .barrier) {
            enqueueReadyWaiter(gate)
        }

        DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
            failReadyWaiterIfNeeded(gate)
        }
    }

    /// Called on `queue` while holding the barrier.
    private static func enqueueReadyWaiter(_ gate: ReadyGate) {
        if _isReady {
            DispatchQueue.main.async { gate.resume(true) }
            return
        }
        if _initializationFailed || !_isConfigured {
            DispatchQueue.main.async { gate.resume(false) }
            return
        }
        pendingCompletions.append(gate)
    }

    private static func failReadyWaiterIfNeeded(_ gate: ReadyGate) {
        DispatchQueue.main.async {
            guard !isReady else { return }
            gate.resume(false)
        }
    }

    static func reset() {
        queue.async(flags: .barrier) {
            generation += 1
            isInitializing = false
            WingifyFme.clearAllInstances()
            _isReady = false
            _isConfigured = false
            _initializationFailed = false
            let readyWaiters = pendingCompletions
            pendingCompletions.removeAll()
            let completions = initializeCompletions
            initializeCompletions.removeAll()
            deliver(readyWaiters: readyWaiters, completions: completions, success: false)
        }
    }

    private static func deliver(
        readyWaiters: [ReadyGate],
        completions: [(Bool) -> Void],
        success: Bool
    ) {
        DispatchQueue.main.async {
            notify(readyWaiters: readyWaiters, completions: completions, success: success)
        }
    }

    private static func notify(
        readyWaiters: [ReadyGate],
        completions: [(Bool) -> Void],
        success: Bool
    ) {
        for waiter in readyWaiters {
            waiter.resume(success)
        }
        for completion in completions {
            completion(success)
        }
    }
}

/// Completes a `waitUntilReady` caller once. Success, failure, reset, and the timeout can all reach it.
private final class ReadyGate: @unchecked Sendable {
    private let lock = NSLock()
    private var resumed = false
    private let completion: (Bool) -> Void

    init(_ completion: @escaping (Bool) -> Void) {
        self.completion = completion
    }

    func resume(_ ready: Bool) {
        lock.lock()
        let shouldResume = !resumed
        resumed = true
        lock.unlock()
        if shouldResume {
            completion(ready)
        }
    }
}
