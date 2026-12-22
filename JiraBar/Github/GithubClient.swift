//
//  GithubClient.swift
//  jiraBar
//
//  Created by Pavel Makhov on 2023-10-29.
//

import Foundation
import Alamofire

@MainActor
public class GithubClient {
    
    func getLatestRelease(completion:@escaping @MainActor @Sendable (LatestRelease?) -> Void) -> Void {
             let headers: HTTPHeaders = [
                 .contentType("application/json"),
                 .accept("application/json")
             ]
             AF.request("https://api.github.com/repos/menubar-apps/JiraBar/releases/latest",
                        method: .get,
                        encoding: JSONEncoding.default,
                        headers: headers)
                 .validate(statusCode: 200..<300)
                 .responseDecodable(of: LatestRelease.self, queue: .main) { response in
                     MainActor.assumeIsolated {
                         switch response.result {
                         case .success(let latestRelease):
                             completion(latestRelease)
                         case .failure(let error):
                             completion(nil)
                             sendNotification(body: error.localizedDescription)
                         }
                     }
                 }
         }
}
