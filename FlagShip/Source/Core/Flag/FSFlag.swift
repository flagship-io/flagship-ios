//
//  Flagship.swift
//  Flagship
//
//  Created by Adel Ferguen on 23/04/2024.
//  Copyright © 2024 FlagShip. All rights reserved.
//

import Foundation

public class FSFlag: NSObject {
    // Key for flag modification
    var key: String
    // Strategy to adopt depending the scenario
    var strategy: FSStrategy?
    // Safer exposure to display warning - by default the value is false
    var isSafeToExpose: Bool = false
    // Default value changing on the fly
    public private(set) var defaultValue: Any? /// Change on the fly
    // Current status - by default the value is not found
    private var _status: FSFlagStatus {
        return strategy?.getStrategy().getFlagStatus(key) ?? .NOT_FOUND
    }
    
    // Status value
    public var status: FSFlagStatus {
        return _status
    }
    
    // Init without a defaultValue
    init(_ aKey: String, _ aStrategy: FSStrategy?) {
        key = aKey
        strategy = aStrategy
    }
    
    /// Getting value for flag
    /// - Parameters:
    ///   - Value: Optional Wingify variable key. When set for a Wingify-backed flag, returns that variable's value; if missing, blank, or type-mismatched, returns `defaultValue`. Ignored for ABTasty flags.
    ///   - defaultValue: input given by the developer
    ///   - visitorExposed: optional input to expose flag
    /// - Returns: Return a flag value. See the documentation for more details
    ///
    /// Examples:
    /// ```
    /// flag.value(defaultValue: "default")
    /// flag.value(Value: "cta", defaultValue: "default-cta")
    /// flag.value(Value: "discount", defaultValue: 0)
    /// flag.value(Value: "jsontest", defaultValue: ["default": "default"] as [String: Any])
    /// ```
    ///
    /// For dashboard **JSON** variables, pass `defaultValue` as `[String: Any]` (or `[Any]` for JSON arrays).
    /// A plain dictionary literal like `["a": "b"]` is inferred as `[String: String]` and will not match
    /// JSON objects that contain numbers/bools.
    public func value<T>(Value valueKey: String? = nil, defaultValue: T?, visitorExposed: Bool = true) -> T? {
        var result: T?
        // Update the default value
        self.defaultValue = defaultValue
        if let flagModification = strategy?.getStrategy().getFlagModification(key) {
            // Wingify: empty or whitespace-only variable key → return defaultValue + warning
            if shouldRejectBlankWingifyValueKey(flagModification, valueKey: valueKey, defaultValue: defaultValue) {
                if visitorExposed {
                    self.visitorExposed()
                }
                return defaultValue
            }

            // Wingify: non-overloaded API with multiple variables → return defaultValue + warning
            if shouldBlockNonOverloadedWingifyValue(flagModification, valueKey: valueKey) {
                if visitorExposed {
                    self.visitorExposed()
                }
                return defaultValue
            }

            let resolvedValue = resolveFlagValue(from: flagModification, Value: valueKey, defaultValue: defaultValue)

            if let resolvedValue = resolvedValue, !(resolvedValue is NSNull) {
                if let typedValue = castFlagValue(resolvedValue, defaultValue: defaultValue) {
                    FlagshipLogManager.Log(level: .ALL, tag: .GET_MODIFICATION, messageToDisplay: .MESSAGE("The value of the flag `\(key)` is `\(typedValue)`"))
                    result = typedValue
                    isSafeToExpose = true
                } else {
                    result = defaultValue
                    var msg = "For the visitor \(strategy?.visitor.visitorId ?? ""), the flag `\(key)` value type does not match. Therefore, the default value \(String(describing: defaultValue)) has been returned"
                    if dictionaryValue(from: resolvedValue) != nil {
                        msg += " Tip: for JSON variables use `defaultValue: [:] as [String: Any]` (a plain `[:]` literal is `[String: String]` and will not match mixed JSON)."
                    }
                    FlagshipLogManager.Log(level: .ALL, tag: .ACTIVATE, messageToDisplay: FSLogMessage.MESSAGE(msg))
                    isSafeToExpose = false
                    FSDataUsageTracking.sharedInstance.proceesTSFlag(crticalPointLabel: .GET_FLAG_VALUE_TYPE_WARNING, f: self, v: strategy?.visitor)
                }
            } else {
                result = defaultValue
                // Avoid the misleading "different type" safer-exposure warning when the value was simply missing
                // (including Wingify holdout / disabled features that still need exposeResult).
                isSafeToExpose = true
                let msg = "For the visitor \(strategy?.visitor.visitorId ?? ""), no value was found for flag `\(key)`\(valueKey.map { " variable `\($0)`" } ?? ""). Therefore, the default value \(String(describing: defaultValue)) has been returned"
                FlagshipLogManager.Log(level: .ALL, tag: .GET_MODIFICATION, messageToDisplay: FSLogMessage.MESSAGE(msg))
            }
            
            /// Activate
            if visitorExposed {
                self.visitorExposed()
            }
            return result
        }
        // Flag is missing. A blank variable key is still an input error and must be reported on its own.
        if isBlankProvidedValueKey(valueKey) {
            logBlankValueKey(defaultValue: defaultValue)
            return defaultValue
        }
        FlagshipLogManager.Log(level: .ALL, tag: .GET_MODIFICATION, messageToDisplay: .MESSAGE("The key doon't exist ===> return the defaultValue"))
        // Send TR on flag not found
        FSDataUsageTracking.sharedInstance.proceesTSFlag(crticalPointLabel: .GET_FLAG_VALUE_FLAG_NOT_FOUND, f: self, v: strategy?.visitor)

        return defaultValue
    }

    /// Resolves the raw value for ABTasty or Wingify (optionally by variable key).
    private func resolveFlagValue<T>(from modification: FSModification, Value valueKey: String?, defaultValue: T?) -> Any? {
        if modification.type == "wingify", let valueKey = usableValueKey(valueKey) {
            if let variableValue = modification.wingifyVariableValue(for: valueKey) {
                return variableValue
            }
            // Sticky / single-var features: apps often pass the feature key as Value.
            // Fall back to the primary modification value when the named variable is missing.
            if valueKey == key || modification.wingifyVariables.count <= 1 {
                return modification.value
            }
            return nil
        }
        // Single Wingify variable (or ABTasty): use the primary modification value
        return modification.value
    }

    /// Wingify call with an empty or whitespace-only variable key (`""`, `" "`).
    /// Logs a warning and signals the caller to return `defaultValue`.
    private func shouldRejectBlankWingifyValueKey<T>(_ modification: FSModification, valueKey: String?, defaultValue: T?) -> Bool {
        guard modification.type == "wingify", isBlankProvidedValueKey(valueKey) else { return false }

        logBlankValueKey(defaultValue: defaultValue)
        return true
    }

    private func logBlankValueKey<T>(defaultValue: T?) {
        isSafeToExpose = true
        let msg = "For the visitor \(strategy?.visitor.visitorId ?? ""), the variable key for flag `\(key)` is empty. Therefore, the default value \(String(describing: defaultValue)) has been returned"
        FlagshipLogManager.Log(level: .ALL, tag: .GET_MODIFICATION, messageToDisplay: .MESSAGE(msg))
    }

    /// A caller-supplied key that is empty or only whitespace. `nil` means the key was omitted.
    private func isBlankProvidedValueKey(_ valueKey: String?) -> Bool {
        guard let valueKey else { return false }
        return valueKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Trims a variable key. Returns nil when the key was omitted or is blank.
    private func usableValueKey(_ valueKey: String?) -> String? {
        guard let valueKey else { return nil }
        let trimmed = valueKey.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Wingify non-overloaded `value(defaultValue:)` with multiple variables:
    /// log a warning and signal the caller to return `defaultValue`.
    private func shouldBlockNonOverloadedWingifyValue(_ modification: FSModification, valueKey: String?) -> Bool {
        guard modification.type == "wingify" else { return false }

        let hasValueKey = usableValueKey(valueKey) != nil
        guard !hasValueKey else { return false }

        let variableCount = max(modification.wingifyVariableCount, modification.wingifyVariables.count)
        guard variableCount > 1 else { return false }

        let msg = "Wingify feature '\(key)' contains multiple variables. Please specify a variable key using .value(Value: \"variableKey\", defaultValue:)."
        FlagshipLogManager.Log(level: .WARNING, tag: .GET_MODIFICATION, messageToDisplay: .MESSAGE(msg))
        return true
    }
    
    @objc public func visitorExposed() {
        /// check if the value function is called before
        if strategy?.getStrategy().getFlagModification(key) != nil {
            // Before activate we should check if the last call of value() function to display the appropriate warning message.
            isSaferExposure()
            // Send activate
            strategy?.getStrategy().activateFlag(self)
            
        } else { // The key was not found
            FlagshipLogManager.Log(level: .ALL, tag: .ACTIVATE, messageToDisplay: FSLogMessage.MESSAGE("For the visitor \"\(strategy?.visitor.visitorId ?? "")\", no flags were found with the key \"\(key)\". As a result, user exposure will not be sent."))
            // Send TR on flag not found
            FSDataUsageTracking.sharedInstance.proceesTSFlag(crticalPointLabel: .VISITOR_EXPOSED_FLAG_NOT_FOUND, f: self, v: strategy?.visitor)
        }
    }
    
    @objc public func exists()->Bool {
        return (strategy?.getStrategy().getModificationInfo(key) != nil)
    }
    
    @objc public func metadata()->FSFlagMetadata {
        if let flagModification = strategy?.getStrategy().getFlagModification(key) {
            return FSFlagMetadata(flagModification)
        }
        return FSFlagMetadata(nil)
    }
    
    /// _ Check the type of flag's value with the default value
    /// _ This check return true when the default value is nil
    private func isSameType_or_DefaultValue_Nil<T>(_ defaultValue: T?, _ value: Any)->Bool {
        /// If the default value given in the getFalg() is nil then the check return true
        if defaultValue == nil {
            isSafeToExpose = true
            return true
        }
        let matchedType = castFlagValue(value, defaultValue: defaultValue) != nil
        isSafeToExpose = matchedType
        return matchedType
    }

    /// Casts a resolved flag value to `T`, including JSON object/array bridging.
    private func castFlagValue<T>(_ value: Any, defaultValue: T?) -> T? {
        if defaultValue == nil {
            return value as? T
        }
        if let typed = value as? T {
            return typed
        }

        let normalized = normalizeJSONLikeValue(value)
        if let typed = normalized as? T {
            return typed
        }

        // JSON objects → dictionary `T` (`[String: Any]`, NSDictionary, …)
        if let dict = dictionaryValue(from: normalized) {
            if let typed = dict as? T { return typed }
            if let typed = (dict as NSDictionary) as? T { return typed }
        }

        // JSON arrays → array `T` (`[Any]`, NSArray, …)
        if let array = arrayValue(from: normalized) {
            if let typed = array as? T { return typed }
            if let typed = (array as NSArray) as? T { return typed }
        }

        return nil
    }

    private func normalizeJSONLikeValue(_ value: Any) -> Any {
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            if (trimmed.hasPrefix("{") && trimmed.hasSuffix("}"))
                || (trimmed.hasPrefix("[") && trimmed.hasSuffix("]")) {
                if let data = trimmed.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) {
                    return json
                }
            }
        }
        return value
    }

    private func dictionaryValue(from value: Any) -> [String: Any]? {
        if let dict = value as? [String: Any] { return dict }
        if let dict = value as? [AnyHashable: Any] {
            var result: [String: Any] = [:]
            for (key, item) in dict {
                result[String(describing: key)] = item
            }
            return result
        }
        if let dict = value as? NSDictionary {
            var result: [String: Any] = [:]
            dict.forEach { key, item in
                result[String(describing: key)] = item
            }
            return result
        }
        return nil
    }

    private func arrayValue(from value: Any) -> [Any]? {
        if let array = value as? [Any] { return array }
        if let array = value as? NSArray {
            return array.map { $0 }
        }
        return nil
    }
}

public extension FSFlag {
    /// Convenience for dashboard JSON object variables. Use this (or `as [String: Any]`) so
    /// mixed-type JSON like `{"age": 10, "name": "parvesh"}` is returned instead of the default.
    func value(Value valueKey: String? = nil, defaultValue: [String: Any], visitorExposed: Bool = true) -> [String: Any] {
        self.value(Value: valueKey, defaultValue: Optional(defaultValue), visitorExposed: visitorExposed) ?? defaultValue
    }

    /// Convenience for dashboard JSON array variables.
    func value(Value valueKey: String? = nil, defaultValue: [Any], visitorExposed: Bool = true) -> [Any] {
        self.value(Value: valueKey, defaultValue: Optional(defaultValue), visitorExposed: visitorExposed) ?? defaultValue
    }
}
