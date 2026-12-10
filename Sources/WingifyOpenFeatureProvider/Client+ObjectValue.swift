/**
 * Copyright 2026 Wingify Software Pvt. Ltd.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import OpenFeature

public extension Client {
    /// Returns every variable on the feature named by the evaluation context attribute `featureKey`.
    ///
    /// Set `featureKey` on the evaluation context before calling this. The result is a list.
    /// Each item has `key`, `value`, `type`, and `id`.
    /// When `featureKey` is missing, or evaluation fails, the result is an empty list.
    /// A context attribute named `key` still selects one JSON variable instead of the full list.
    ///
    /// - Returns: Every variable on the feature, or an empty list when the feature cannot be resolved.
    func getObjectValue() -> Value {
        let featureKey = OpenFeatureAPI.shared
            .getEvaluationContext()?
            .getValue(key: "featureKey")?
            .asString()?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !featureKey.isEmpty else {
            return .list([])
        }
        return getObjectValue(key: featureKey, defaultValue: .list([]))
    }

    /// Returns every variable on a feature flag.
    ///
    /// `key` is the feature key only. Do not append a variable key.
    /// The result is a list. Each item has `key`, `value`, `type`, and `id`.
    /// When evaluation fails, the result is an empty list.
    /// To read one JSON variable, call `getObjectValue(key:defaultValue:)` with `featureKey.variableKey`.
    ///
    /// - Parameter key: The Wingify feature key.
    /// - Returns: Every variable on the feature, or an empty list when evaluation fails.
    func getObjectValue(key: String) -> Value {
        getObjectValue(key: key, defaultValue: .list([]))
    }
}
