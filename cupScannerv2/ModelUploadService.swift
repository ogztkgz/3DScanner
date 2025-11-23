import Foundation
import SwiftUI
import Supabase

@MainActor
class ModelUploadService: ObservableObject {
    @Published var isUploading = false
    @Published var uploadProgress: Double = 0.0
    @Published var uploadError: String?
    @Published var uploadedModelURL: String?
    
    private var supabase: SupabaseClient {
        SupabaseConfig.client
    }
    private let bucketName = SupabaseConfig.bucketName
    
    func uploadModel(modelURL: URL, modelName: String? = nil) async throws -> String {
        print("Upload başlatılıyor... Model URL: \(modelURL.path)")
        
        await MainActor.run {
            isUploading = true
            uploadProgress = 0.0
            uploadError = nil
            uploadedModelURL = nil
        }
        
        defer {
            Task { @MainActor in
                isUploading = false
            }
        }
        
        do {
            await MainActor.run {
                uploadProgress = 0.05
            }
            
            var finalModelURL = modelURL
            var isConverted = false
            let fileExtension = modelURL.pathExtension.lowercased()
            
            await MainActor.run {
                uploadProgress = 0.3
            }
       
            guard FileManager.default.fileExists(atPath: finalModelURL.path) else {
                print("Dosya bulunamadı: \(finalModelURL.path)")
                throw UploadError.serverError("Dosya bulunamadı: \(finalModelURL.path)")
            }
            print("Dosya okunuyor... Boyut: \(finalModelURL.path)")
            let fileData = try Data(contentsOf: finalModelURL)
            print("Dosya okundu. Boyut: \(fileData.count) bytes")
            
            if fileData.isEmpty {
                print("Dosya boş!")
                throw UploadError.serverError("Dosya boş")
            }
            
            await MainActor.run {
                uploadProgress = 0.4
            }
            
            let timestamp = Int(Date().timeIntervalSince1970 * 1000)
            
            let randomString = UUID().uuidString.prefix(8)
            
            let fileName = modelName?.replacingOccurrences(of: " ", with: "_") ?? "model_\(timestamp)"
            
            let finalExtension = isConverted ? "glb" : (finalModelURL.pathExtension.isEmpty ? "usdz" : finalModelURL.pathExtension)
            
            let fullFileName = "\(fileName)_\(randomString).\(finalExtension)"

            let storagePath = fullFileName
            print("Storage path: \(storagePath)")
            print("Bucket: \(bucketName)")
            
            await MainActor.run {
                uploadProgress = 0.5
            }
            
            let client = self.supabase
            print("Supabase client hazır")
            
            await MainActor.run {
                uploadProgress = 0.6
            }

            print("Supabase Storage'a yükleniyor...")
            do {
                _ = try await client.storage
                    .from(bucketName)
                    .upload(
                        path: storagePath,
                        file: fileData,
                        options: FileOptions(
                            cacheControl: "3600",
                            contentType: isConverted ? "model/gltf-binary" : "model/vnd.usdz+zip",
                            upsert: true
                        )
                    )
                print("Dosya başarıyla yüklendi!")
            } catch {
                print("Upload hatası: \(error)")
                print("Error type: \(type(of: error))")
                if let nsError = error as NSError? {
                    print("Error domain: \(nsError.domain)")
                    print("Error code: \(nsError.code)")
                    print("Error description: \(nsError.localizedDescription)")
                }
                throw error
            }
            
            await MainActor.run {
                uploadProgress = 0.9
            }
  
            let publicURL = SupabaseConfig.getPublicURL(path: storagePath)
            
            // Localhost görüntüleme için
            // Format: 192.168.1.170:3000/view.html?file=Deneme13_E8BC79AE.usdz&glb=%2Fmodels%2FDeneme13_E8BC79AE.glb
            let localhostURL = SupabaseConfig.localhostURL

            let fileNameWithoutExtension = storagePath.replacingOccurrences(of: ".\(fileExtension)", with: "")
            let glbPath = "/models/\(fileNameWithoutExtension).glb"
            let encodedGlbPath = glbPath.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? glbPath
            let viewURL = "\(localhostURL)/view.html?file=\(storagePath)&glb=\(encodedGlbPath)"
            
            await MainActor.run {
                uploadedModelURL = viewURL
                uploadProgress = 1.0
            }
            
            return viewURL
            
        } catch {
            print("Upload işlemi sırasında hata oluştu!")
            print("Error: \(error)")
            
            let errorMessage: String
            
            if let nsError = error as NSError? {
                print("NSError - Domain: \(nsError.domain), Code: \(nsError.code)")
                print("UserInfo: \(nsError.userInfo)")
                if nsError.domain.contains("Storage") || nsError.domain.contains("supabase") {
                    errorMessage = "Supabase Storage hatası (Code: \(nsError.code)): \(nsError.localizedDescription)"
                } else {
                    errorMessage = "Hata (Code: \(nsError.code)): \(nsError.localizedDescription)"
                }
            } else {
                errorMessage = error.localizedDescription
            }
            
            print("Hata mesajı: \(errorMessage)")
            
            await MainActor.run {
                uploadError = errorMessage
                uploadProgress = 0.0
            }
            
            throw UploadError.serverError(errorMessage)
        }
    }
}

enum UploadError: LocalizedError {
    case invalidResponse
    case serverError(String)
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Geçersiz sunucu yanıtı"
        case .serverError(let message):
            return "Sunucu hatası: \(message)"
        case .networkError(let error):
            return "Ağ hatası: \(error.localizedDescription)"
        }
    }
}
