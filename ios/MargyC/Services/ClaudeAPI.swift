import Foundation

/// Клиент Anthropic Messages API со стримингом (SSE).
enum ClaudeAPI {
    struct APIError: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func stream(key: String, model: String, system: String,
                       messages: [(role: String, content: String)]) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { cont in
            let task = Task {
                do {
                    var req = URLRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
                    req.httpMethod = "POST"
                    req.timeoutInterval = 120
                    req.setValue(key, forHTTPHeaderField: "x-api-key")
                    req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
                    req.setValue("application/json", forHTTPHeaderField: "content-type")
                    var body: [String: Any] = [
                        "model": model,
                        "max_tokens": 4096,
                        "stream": true,
                        "messages": messages.map { ["role": $0.role, "content": $0.content] },
                    ]
                    if !system.isEmpty { body["system"] = system }
                    req.httpBody = try JSONSerialization.data(withJSONObject: body)

                    let (bytes, resp) = try await URLSession.shared.bytes(for: req)
                    guard let http = resp as? HTTPURLResponse else { throw APIError(message: "No response") }
                    if http.statusCode != 200 {
                        var data = Data()
                        for try await b in bytes { data.append(b) }
                        throw APIError(message: errorMessage(data) ?? "HTTP \(http.statusCode)")
                    }
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let json = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                        guard let d = json.data(using: .utf8),
                              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { continue }
                        let type = o["type"] as? String
                        if type == "content_block_delta",
                           let delta = o["delta"] as? [String: Any], let t = delta["text"] as? String {
                            cont.yield(t)
                        } else if type == "error" {
                            let m = (o["error"] as? [String: Any])?["message"] as? String
                            throw APIError(message: m ?? "API error")
                        }
                    }
                    cont.finish()
                } catch {
                    cont.finish(throwing: error)
                }
            }
            cont.onTermination = { _ in task.cancel() }
        }
    }

    private static func errorMessage(_ data: Data) -> String? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let e = o["error"] as? [String: Any] else { return nil }
        return e["message"] as? String
    }
}
