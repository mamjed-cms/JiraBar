//
//  Keychain.swift
//  jiraBar
//
//  Created by Pavel Makhov on 2022-09-14.
//

import SwiftUI
import Defaults
import KeychainAccess
import Foundation
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "JiraBar", category: "Keychain")

typealias FromKeychain = KeychainStorage
typealias KeychainKeys = KeychainAccessKey

@propertyWrapper
struct KeychainStorage: DynamicProperty {
    
    private let key: KeychainAccessKey
    @ObservedObject
    private var observable: ObservableString
    
    init(wrappedValue: String = "", _ key: KeychainAccessKey) {
        self.key = key
        
        let presentObservable: ObservableString? = ObservablesStore.store[key]
        
        if presentObservable != nil {
            self.observable = presentObservable!
        } else {
            self.observable = ObservableString(key)
            ObservablesStore.store[key] = self.observable
        }
    }
    
    var wrappedValue: String {
        get  { observable.value }
        
        nonmutating set {
            observable.value = newValue
        }
    }
    
    var projectedValue: Binding<String> { $observable.value }

    /// True when the latest write to the Keychain failed (settings §3.1 Keychain write failed).
    var lastWriteFailed: Bool { !observable.lastWriteSucceeded }
}

private class ObservableString: ObservableObject {

    let key: KeychainAccessKey
    private let secret: CachedSecret
    
    init(_ key: KeychainAccessKey) {
        self.key = key
        let name = key.keyName
        self.secret = CachedSecret(
            read: { try Keychain().get(name) },
            write: { newValue in
                if newValue.isEmpty {
                    // Keychain does not want to save empty value
                    try Keychain().remove(name)
                } else {
                    try Keychain().set(newValue, key: name)
                }
            }
        )
    }
    
    var value: String {
        get {
            secret.value { [key] error in
                logger.error("Keychain read failed for \(key.keyName, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
        
        set {
            objectWillChange.send()
            lastWriteSucceeded = secret.set(newValue) { [key] error in
                logger.error("Keychain write failed for \(key.keyName, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    /// The result of the latest write; a failed write keeps the previously cached value.
    private(set) var lastWriteSucceeded = true
}

struct KeychainAccessKey: Hashable {
    let keyName: String
    
    init(key: String) {
        self.keyName = key
    }
}

@MainActor
private struct ObservablesStore {
    static var store: [KeychainAccessKey: ObservableString] = [:]
}
