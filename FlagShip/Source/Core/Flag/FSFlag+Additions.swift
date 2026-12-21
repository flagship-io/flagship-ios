//
//  FSFlag+Additions.swift
//  Flagship
//
//  Created by Adel Ferguen on 04/06/2024.
//  Copyright © 2024 FlagShip. All rights reserved.
//

import Foundation

public extension FSFlag {
    internal func isSaferExposure() {
        var outPutMsg = ""
        if isSafeToExpose {
            outPutMsg = "It okay to expose the \"\(key)\" flag, all conditions seems to be correct"
        } else {
            if defaultValue == nil {
                outPutMsg = "Visitor \"\(strategy?.visitor.visitorId ?? "")\", the flag with the key \"\(key)\" has been exposed without calling the `getValue` method first"
                // Send Troubleshooting hit
                FSDataUsageTracking.sharedInstance.proceesTSFlag(crticalPointLabel: .FLAG_EXPOSED_BEFORE_CALLING_VALUE_METHOD, f: self, v: strategy?.visitor)

            } else {
                outPutMsg = "For the visitor \"\(strategy?.visitor.visitorId ?? "")\", the flag with key \"\(key)\" has a different type compared to the default value. Therefore, the default value \"\(defaultValue ?? "")\" has been returned."
            }
        }
        FlagshipLogManager.Log(level: .INFO, tag: .ACTIVATE, messageToDisplay: FSLogMessage.MESSAGE(outPutMsg))
    }

    /// _ Objective-c
    @available(swift, obsoleted: 1.0, message: "For Objective_C use only")
    @objc func value(defaultValue: Any, visitorExposed: Bool = true) -> Any {
        switch defaultValue {
            case _ as String:
                /// Compare with String
                return self.value(variableKey: nil, defaultValue: defaultValue as? String, visitorExposed: visitorExposed) ?? defaultValue
            case _ as Int:
                /// Compare with Int
                return self.value(variableKey: nil, defaultValue: defaultValue as? Int, visitorExposed: visitorExposed) ?? defaultValue
            case _ as Bool:
                /// Compare with Boolean
                return self.value(variableKey: nil, defaultValue: defaultValue as? Bool, visitorExposed: visitorExposed) ?? defaultValue

            case _ as Double:
                /// Compare with Double
                return self.value(variableKey: nil, defaultValue: defaultValue as? Double, visitorExposed: visitorExposed) ?? defaultValue

            case _ as [Any]:
                /// Compare with Array
                return self.value(variableKey: nil, defaultValue: defaultValue as? [Any], visitorExposed: visitorExposed) ?? defaultValue

            case _ as [String: Any]:
                /// Compare with Dictionary
                return self.value(variableKey: nil, defaultValue: defaultValue as? [String: Any], visitorExposed: visitorExposed) ?? defaultValue

            default:
                return defaultValue
        }
    }

    /// Objective-C: Wingify variable lookup by key.
    @available(swift, obsoleted: 1.0, message: "For Objective_C use only")
    @objc func value(variableKey valueKey: String, defaultValue: Any, visitorExposed: Bool = true) -> Any {
        switch defaultValue {
            case _ as String:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? String, visitorExposed: visitorExposed) ?? defaultValue
            case _ as Int:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? Int, visitorExposed: visitorExposed) ?? defaultValue
            case _ as Bool:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? Bool, visitorExposed: visitorExposed) ?? defaultValue
            case _ as Double:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? Double, visitorExposed: visitorExposed) ?? defaultValue
            case _ as [Any]:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? [Any], visitorExposed: visitorExposed) ?? defaultValue
            case _ as [String: Any]:
                return self.value(variableKey: valueKey, defaultValue: defaultValue as? [String: Any], visitorExposed: visitorExposed) ?? defaultValue
            default:
                return defaultValue
        }
    }
}
