//
//  DMUnLoader
//
//  Created by Mykola Dementiev
//

@testable import DMUnLoader
import XCTest

final class DMAppErrorLocalizedTests: XCTestCase {
    
    // MARK: ResourceError Tests
    
    func testResourceErrorLocalizedDescriptions() {
        let notAvailableError = DMAppError.ResourceError.notAvailable
        XCTAssertEqual(notAvailableError.errorDescription,
                       "The requested resource is not available.")
        
        let underlyingError = NSError(domain: "TestDomain",
                                      code: 1,
                                      userInfo: [NSLocalizedDescriptionKey: "Underlying error"])
        let errorWithError = DMAppError.ResourceError.error(underlyingError)
        XCTAssertEqual(errorWithError.errorDescription, "Underlying error")
    }
    
    // MARK: NetworkError Tests
    
    // swiftlint:disable:next function_body_length
    func testNetworkErrorLocalizedDescriptions() throws {
        let inaccessibleError = DMAppError.NetworkError.inaccessible
        XCTAssertEqual(
            inaccessibleError.errorDescription,
            "The network is inaccessible. Please check your internet connection.",
            ".inaccessible should describe the missing connection"
        )

        let urlError = URLError(.notConnectedToInternet)
        let urlErrorCase = DMAppError.NetworkError.urlError(urlError)
        XCTAssertEqual(
            urlErrorCase.errorDescription,
            urlError.localizedDescription,
            ".urlError should forward the description of the URLError"
        )

        let generalError = NSError(domain: "TestDomain",
                                   code: 1,
                                   userInfo: [NSLocalizedDescriptionKey: "General error"])
        let generalErrorCase = DMAppError.NetworkError.generalError(generalError)
        XCTAssertEqual(
            generalErrorCase.errorDescription,
            "General error",
            ".generalError should forward the description of the wrapped error"
        )

        let noResponseError = DMAppError.NetworkError.noResponse
        XCTAssertEqual(
            noResponseError.errorDescription,
            "No response was received from the server.",
            ".noResponse should describe the missing response"
        )

        let url = try XCTUnwrap(URL(string: "http://example.com"), "the fixture URL should be valid")
        let invalidResponse = URLResponse(url: url,
                                          mimeType: nil,
                                          expectedContentLength: 0,
                                          textEncodingName: nil)
        let invalidResponseTypeError = DMAppError.NetworkError.invalidResponseType(invalidResponse)
        XCTAssertEqual(
            invalidResponseTypeError.errorDescription,
            "Invalid response type received.",
            ".invalidResponseType should show no internal description of the response"
        )

        let httpResponse = try XCTUnwrap(
            HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil),
            "the fixture response with status 200 should be created"
        )
        let noResponseDataError = DMAppError.NetworkError.noResponseData(httpResponse)
        XCTAssertEqual(
            noResponseDataError.errorDescription,
            "The server returned an empty response for status code 200.",
            ".noResponseData should name the status code of the empty response"
        )

        let endpointResponse = try XCTUnwrap(
            HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil),
            "the fixture response with status 404 should be created"
        )
        let endpointError = DMAppError.NetworkError.endpointError(endpointResponse, nil)
        XCTAssertEqual(
            endpointError.errorDescription,
            "Endpoint error with status code 404.",
            ".endpointError should name the status code"
        )
        
        let customErrorWithDescription = DMAppError.NetworkError.custom(
            errorCode: 500,
            errorDescription: "Custom error message"
        )
        XCTAssertEqual(
            customErrorWithDescription.errorDescription,
            "Custom error message",
            "Custom error should return the provided error description"
        )
        
        let customErrorWithoutDescription = DMAppError.NetworkError.custom(
            errorCode: 404,
            errorDescription: nil
        )
        XCTAssertEqual(
            customErrorWithoutDescription.errorDescription,
            "A custom network error occurred.",
            "Custom error without description should return the default fallback message"
        )
    }
    
    // MARK: DMAppError Tests
    
    func testDMAppErrorLocalizedDescriptions() {
        let resourceError = DMAppError.resourceError(type: .notAvailable)
        XCTAssertEqual(
            resourceError.errorDescription,
            "The requested resource is not available.",
            "a resource error gives the text of its type"
        )

        let networkError = DMAppError.network(type: .inaccessible)
        XCTAssertEqual(
            networkError.errorDescription,
            "The network is inaccessible. Please check your internet connection.",
            "a network error gives the text of its type"
        )

        let customError = DMAppError.custom("Custom error description")
        XCTAssertEqual(
            customError.errorDescription,
            "Custom error description",
            "a custom error gives its own text"
        )

        let generalError = DMAppError.generalError(ReportedError(errorDescription: "Underlying error"))
        XCTAssertEqual(
            generalError.errorDescription,
            "Underlying error",
            "a general error gives the text of the error it holds"
        )
    }
}

/// An error type of the kind that `DMError` is for: one that the code using the library declares.
private struct ReportedError: DMError {
    let errorDescription: String?
}
