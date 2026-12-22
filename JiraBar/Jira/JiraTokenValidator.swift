//
//  TokenValidator.swift
//  jiraBar
//
//  Created by Pavel Makhov on 2022-09-14.
//

import Foundation
import SwiftUI
import Observation

@MainActor
@Observable
class JiraTokenValidator {
    
    var iconName: String = "clock.fill"
    var iconColor: Color = Color(.systemGray)
    
    /// Spoken description of the result icon (VoiceOver only).
    var accessibilityDescription: String {
        switch iconName {
        case "checkmark.circle.fill": return "Credentials valid"
        case "exclamationmark.circle.fill": return "Credentials invalid"
        default: return "Credentials not verified yet"
        }
    }
    
    func setLoading() {
        
        self.iconName = "clock.fill"
        self.iconColor = Color(.systemGray)
    }
    
    func setInvalid() {
        self.iconName = "exclamationmark.circle.fill"
        self.iconColor = Color(.systemRed)
    }
    
    func setValid() {
        self.iconName = "checkmark.circle.fill"
        self.iconColor = Color(.systemGreen)
        
    }
    
    func validate() {
        setLoading()
        
        JiraClient().validateCredentials() { result in
            Task { @MainActor in
                if result {
                    self.setValid()
                }
                else {
                    self.setInvalid()
                }
            }
        }
    }
}
