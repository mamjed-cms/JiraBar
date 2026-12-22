//
//  TokenValidator.swift
//  jiraBar
//
//  Created by Pavel Makhov on 2022-09-14.
//

import Foundation
import SwiftUI

@MainActor
class JiraTokenValidator: ObservableObject {
    
    @Published var iconName: String = "clock.fill"
    @Published var iconColor: Color = Color(.systemGray)
    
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
