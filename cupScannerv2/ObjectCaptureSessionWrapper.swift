import Foundation
import RealityKit
import SwiftUI

@MainActor
class ObjectCaptureSessionWrapper: ObservableObject {
    let session: ObjectCaptureSession
    
    init() {
        self.session = ObjectCaptureSession()
    }
}

