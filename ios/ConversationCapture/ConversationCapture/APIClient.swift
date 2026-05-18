import Foundation

enum APIClientError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case serverError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "The backend URL is invalid."
        case .invalidResponse:
            return "The backend returned an invalid response."
        case .serverError(let status, let body):
            return "Backend error \(status): \(body)"
        }
    }
}

struct APIClient {
    var baseURLString: String

    func analyzeAudio(fileURL: URL) async throws -> AnalyzeResponse {
        guard let baseURL = URL(string: baseURLString) else {
            throw APIClientError.invalidBaseURL
        }

        let endpoint = baseURL.appending(path: "analyze")
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        let filename = fileURL.lastPathComponent
        let audioData = try Data(contentsOf: fileURL)
        body.appendMultipartFile(
            fieldName: "file",
            filename: filename,
            mimeType: "audio/mp4",
            fileData: audioData,
            boundary: boundary
        )
        body.appendString("--\(boundary)--\r\n")
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIClientError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw APIClientError.serverError(httpResponse.statusCode, body)
        }

        let decoder = JSONDecoder()
        return try decoder.decode(AnalyzeResponse.self, from: data)
    }
}

private extension Data {
    mutating func appendString(_ string: String) {
        append(Data(string.utf8))
    }

    mutating func appendMultipartFile(
        fieldName: String,
        filename: String,
        mimeType: String,
        fileData: Data,
        boundary: String
    ) {
        appendString("--\(boundary)\r\n")
        appendString("Content-Disposition: form-data; name=\"\(fieldName)\"; filename=\"\(filename)\"\r\n")
        appendString("Content-Type: \(mimeType)\r\n\r\n")
        append(fileData)
        appendString("\r\n")
    }
}
