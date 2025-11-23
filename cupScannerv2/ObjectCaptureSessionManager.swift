import Foundation
import RealityKit
import SwiftUI

@MainActor
class ObjectCaptureSessionManager: ObservableObject {
    private var _session: ObjectCaptureSession?
    
    var session: ObjectCaptureSession? {
        return _session
    }
    
    @Published var isProcessing = false
    @Published var processingProgress: Double = 0.0
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var generatedModelURL: URL?
    @Published var isSessionStarted = false
    @Published var guidanceText: String = ""
    
    // 3 seviyeli tarama yönetimi
    enum Orbit: Int, CaseIterable, Comparable {
        case orbit1, orbit2, orbit3
        
        var displayName: String {
            switch self {
            case .orbit1: return "1. Aşama"
            case .orbit2: return "2. Aşama"
            case .orbit3: return "3. Aşama"
            }
        }
        
        func next() -> Orbit? {
            switch self {
            case .orbit1: return .orbit2
            case .orbit2: return .orbit3
            case .orbit3: return nil // Tüm orbitler tamamlandı
            }
        }
        
        func feedbackString(isObjectFlippable: Bool) -> String {
            switch self {
            case .orbit1:
                return "Objeyi yavaşça çevirerek tüm yönlerini tarayın"
            case .orbit2, .orbit3:
                if isObjectFlippable {
                    //objenin yan çevirilebilir olup olmadığını kullanıcıya sorulmadan halledilmeli
                    return "Objeyi yan çevirin ve tekrar tüm yönlerini tarayın veya alçaktan tekrar tarayın"
                } else {
                    if self == .orbit2 {
                        return "Alçaktan objeyi tekrar tarayın"
                    } else {
                        return "Yukarıdan objeyi tekrar tarayın"
                    }
                }
            }
        }
        
        static func < (lhs: Orbit, rhs: Orbit) -> Bool {
            return lhs.rawValue < rhs.rawValue
        }
    }
    
    @Published var currentOrbit: Orbit = .orbit1
    @Published var isObjectFlippable: Bool = true
    @Published var showOrbitCompleteSheet: Bool = false
    @Published var isThirdOrbitCompleted: Bool = false
    
    private var imagesDirectory: URL?
    private var checkpointDirectory: URL?
    private var photogrammetrySession: PhotogrammetrySession?
    
    init() {
    }
    
    func setSession(_ session: ObjectCaptureSession) {
        self._session = session
    }
    
    func getDocumentsDir() -> URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    
    func startSession() {
        
        guard !isSessionStarted else { return }

        guard let session = _session else {
            errorMessage = "Session oluşturulamadı"
            showError = true
            return
        }
        
        let documentsDir = getDocumentsDir()
        
        // Her tarama sessioni için benzersiz dizinler oluştur
        let sessionID = UUID().uuidString
        let imagesDir = documentsDir.appendingPathComponent("Images_\(sessionID)/")
        let snapshotsDir = documentsDir.appendingPathComponent("Snapshots_\(sessionID)/")
        
        do {
            // Eski dizinleri sil aksi halde eski dizinler kalabiliyor ve hata veriyordu. Bu yüzden her tarama için yukarıda benzersiz dizin oluşturuyoruz ve eski dizinleri siliyoruz
            if FileManager.default.fileExists(atPath: imagesDir.path) {
                try FileManager.default.removeItem(at: imagesDir)
            }
            if FileManager.default.fileExists(atPath: snapshotsDir.path) {
                try FileManager.default.removeItem(at: snapshotsDir)
            }
            
            // Yeni boş dizinler oluştur
            try FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: snapshotsDir, withIntermediateDirectories: true)
            
            self.imagesDirectory = imagesDir
            self.checkpointDirectory = snapshotsDir
        } catch {
            errorMessage = "Dizin oluşturulamadı: \(error.localizedDescription)"
            showError = true
            return
        }
        
        var configuration = ObjectCaptureSession.Configuration()
        configuration.checkpointDirectory = snapshotsDir
        configuration.isOverCaptureEnabled = false // iOS için false
        
        //imagesDirectory boş olmalı!
        session.start(
            imagesDirectory: imagesDir,
            configuration: configuration
        )
        
        isSessionStarted = true
    }
    
    func beginNextOrbit() {
        guard let session = _session else { return }
       
        isThirdOrbitCompleted = false
        isObjectFlippable = !session.feedback.contains(.objectNotFlippable)
        //Burada çevrilebilir olup olmadığı kontrol ediliyor fakat entegrasyonda sıkıntılar var
        if isObjectFlippable {
            
            session.beginNewScanPassAfterFlip()
        } else {
            
            session.beginNewScanPass()
        }
        
        if let nextOrbit = currentOrbit.next() {
            currentOrbit = nextOrbit
        }
        
        showOrbitCompleteSheet = false
    }
    
    func markThirdOrbitCompleted() {
        isThirdOrbitCompleted = true
    }
    
    func startReconstruction() {
        guard let imagesDirectory = imagesDirectory,
              let checkpointDirectory = checkpointDirectory else {
            errorMessage = "Dizinler bulunamadı"
            showError = true
            return
        }
        
        isProcessing = true
        processingProgress = 0.0
        
         Task {
         await performReconstruction(imagesDirectory: imagesDirectory, checkpointDirectory: checkpointDirectory)
         }
         }
         
         private func performReconstruction(imagesDirectory: URL, checkpointDirectory: URL) async {
         do {
         var configuration = PhotogrammetrySession.Configuration()
         configuration.checkpointDirectory = checkpointDirectory
         
         let photogrammetrySession = try PhotogrammetrySession(
         input: imagesDirectory,
         configuration: configuration
         )
         
         await MainActor.run {
         self.photogrammetrySession = photogrammetrySession
         self.guidanceText = "Reconstruction başlatıldı..."
         }
         
         let modelURL = await MainActor.run {
         self.getDocumentsDir().appendingPathComponent("model_\(UUID().uuidString).usdz")
         }
         
         // İşle
         let request = PhotogrammetrySession.Request.modelFile(url: modelURL)
         try photogrammetrySession.process(requests: [request])
         
         // Çıktıları izle
         for try await output in photogrammetrySession.outputs {
         switch output {
         case .inputComplete:
         await MainActor.run {
         self.processingProgress = 0.1
         self.guidanceText = "Fotoğraflar işleniyor..."
         }
         
         case .requestProgress(let request, let fractionComplete):
         await MainActor.run {
         self.processingProgress = 0.1 + (fractionComplete * 0.9)
         self.guidanceText = "İşleniyor..."
         }
         
         case .requestComplete(let request, let result):
         switch request {
         case .modelFile(let url, _, _):
         // Dosya var mı kontrol et
         if FileManager.default.fileExists(atPath: url.path) {
         await MainActor.run {
         self.isProcessing = false
         self.generatedModelURL = url
         self.guidanceText = "Model başarıyla oluşturuldu!"
         }
         return
         } else {
         await MainActor.run {
         self.isProcessing = false
         self.errorMessage = "Model dosyası bulunamadı: \(url.path)"
         self.showError = true
         }
         return
         }
         default:
         break
         }
         
         case .requestError(let request, let error):
         await MainActor.run {
         self.isProcessing = false
         self.errorMessage = "Reconstruction hatası: \(error.localizedDescription)\n\nDetay: \(error)"
         self.showError = true
         }
         return
         
         case .processingComplete:
         await MainActor.run {
         self.isProcessing = false
         }
         return
         
         @unknown default:
         continue
         }
         }
         } catch {
         await MainActor.run {
         self.isProcessing = false
         self.errorMessage = "Reconstruction başlatılamadı: \(error.localizedDescription)\n\nHata tipi: \(type(of: error))\n"
         self.showError = true
         }
       }
    }
}


