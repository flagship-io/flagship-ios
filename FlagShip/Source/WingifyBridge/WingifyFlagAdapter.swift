//
//  WingifyFlagAdapter.swift
//  Flagship
//

import Foundation
@_spi(FlagshipWingify) import Flagship
import Wingify_FME

enum WingifyFlagAdapter {
    /// Maps a Wingify `FlagCollection` into ABTasty `[featureKey: FSModification]`.
    /// Includes disabled/holdout features so `value()` / `visitorExposed()` can still call `exposeResult`
    /// and flush deferred `vwo_variationShown` (including holdout) impressions.
    static func map(collection: FlagCollection) -> [String: FSModification] {
        var modifications: [String: FSModification] = [:]
        collection.forEach { featureKey, getFlag in
            if let modification = map(featureKey: featureKey, getFlag: getFlag) {
                modifications[featureKey] = modification
            }
        }
        return modifications
    }

    /// Maps a Wingify `GetFlag` result into an ABTasty `FSModification`.
    /// Stores all variables so `FSFlag.value(variableKey:defaultValue:)` can look them up by key.
    /// Disabled / holdout results are kept with an empty variable map so exposure can still run.
    static func map(featureKey: String, getFlag: GetFlag) -> FSModification? {
        let variables = getFlag.getVariables()
        let variableCount = variables.count
        var variablesMap: [String: Any] = [:]
        var firstVariableKey: String?
        for variable in variables {
            let variableKey = (variable["key"] as? String) ?? ""
            guard !variableKey.isEmpty, let variableValue = variable["value"] else { continue }
            if firstVariableKey == nil {
                firstVariableKey = variableKey
            }
            let variableType = (variable["type"] as? String)?.lowercased() ?? ""
            variablesMap[variableKey] = normalizeVariableValue(variableValue, type: variableType)
        }

        // Holdout / disabled: no variables. Keep a stub modification so Flagship can expose.
        guard getFlag.isEnabled() else {
            return FSModification.fromWingify(
                featureKey: featureKey,
                value: NSNull(),
                campaignId: featureKey,
                variationId: "0",
                campaignName: featureKey,
                campaignType: "wingify",
                wingifyVariables: [:],
                wingifyVariableCount: 0
            )
        }

        let value: Any
        if variableCount > 1, let firstVariableKey, let firstValue = variablesMap[firstVariableKey] {
            value = firstValue
        } else if let primaryValue = variablesMap[featureKey] {
            value = primaryValue
        } else if let firstVariableKey, let firstValue = variablesMap[firstVariableKey] {
            value = firstValue
        } else {
            let fallback = getFlag.getVariable(key: featureKey, defaultValue: NSNull())
            if fallback is NSNull { return nil }
            value = fallback
        }

        // Copy the primary value under the feature key so `.value(variableKey: featureKey)` works.
        // This alias is not an extra variable: `wingifyVariableCount` stays the real Wingify count.
        if variablesMap[featureKey] == nil {
            variablesMap[featureKey] = value
        }

        return FSModification.fromWingify(
            featureKey: featureKey,
            value: value,
            campaignId: featureKey,
            variationId: "0",
            campaignName: featureKey,
            campaignType: "wingify",
            wingifyVariables: variablesMap,
            wingifyVariableCount: variableCount
        )
    }

    /// Ensures dashboard JSON variables are real objects/arrays (not leftover JSON strings).
    private static func normalizeVariableValue(_ value: Any, type: String) -> Any {
        if type == "json" {
            if let string = value as? String {
                return parseJSONString(string) ?? value
            }
            if value is NSDictionary || value is NSArray || value is [String: Any] || value is [Any] {
                return value
            }
        }
        // Some payloads omit type but still ship object/array values.
        if let string = value as? String, looksLikeJSONString(string) {
            return parseJSONString(string) ?? value
        }
        return value
    }

    private static func looksLikeJSONString(_ string: String) -> Bool {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed.hasPrefix("{") && trimmed.hasSuffix("}"))
            || (trimmed.hasPrefix("[") && trimmed.hasSuffix("]"))
    }

    private static func parseJSONString(_ string: String) -> Any? {
        guard let data = string.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }
}
