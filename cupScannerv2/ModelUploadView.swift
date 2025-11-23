import SwiftUI

struct ModelUploadView: View {
    @ObservedObject var uploadService: ModelUploadService
    let modelURL: URL
    @Environment(\.dismiss) private var dismiss
    @State private var modelName: String = ""
    var onUploadComplete: (() -> Void)? = nil
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                if uploadService.isUploading {
                    VStack(spacing: 20) {
                        ProgressView(value: uploadService.uploadProgress)
                            .progressViewStyle(LinearProgressViewStyle())
                            .frame(height: 8)
                        
                        Text("Yükleniyor...")
                            .font(.headline)
                        
                        Text("\(Int(uploadService.uploadProgress * 100))%")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding()
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "cloud.arrow.up")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                        
                        Text("Modeli Web'e Yükle")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Model Supabase Storage'a yüklenecek ve web'de görüntülenebilecek")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        TextField("Model Adı (Opsiyonel)", text: $modelName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .padding(.horizontal)
                        
                        Button(action: {
                            uploadService.uploadError = nil
                            uploadModel()
                        }) {
                            Text(uploadService.isUploading ? "Yükleniyor..." : "Yükle")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(uploadService.isUploading ? Color.gray : Color.orange)
                                .cornerRadius(12)
                        }
                        .disabled(uploadService.isUploading)
                        .padding(.horizontal)
                    }
                    .padding()
                }
                
                if let error = uploadService.uploadError {
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.red)
                        .padding()
                }
            }
            .navigationTitle("Web'e Yükle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !uploadService.isUploading {
                        Button("Kapat") {
                            dismiss()
                        }
                    }
                }
            }
        }
    }
    
    private func uploadModel() {
        
        guard FileManager.default.fileExists(atPath: modelURL.path) else {
            print("Model dosyası bulunamadı: \(modelURL.path)")
            uploadService.uploadError = "Model dosyası bulunamadı. Lütfen tekrar deneyin."
            return
        }
        
        Task {
            do {
                let name = modelName.isEmpty ? nil : modelName
                print("Upload başlatılıyor - Model: \(modelURL.lastPathComponent), İsim: \(name ?? "yok")")
                _ = try await uploadService.uploadModel(modelURL: modelURL, modelName: name)
                print("Upload başarıyla tamamlandı!")
                await MainActor.run {
                    dismiss()
                    onUploadComplete?()
                }
            } catch {
                
                print("Upload hatası: \(error.localizedDescription)")
                if let uploadError = error as? UploadError {
                    print("Upload error details: \(uploadError.errorDescription ?? "Bilinmeyen hata")")
                }
               
                await MainActor.run {
                    if uploadService.uploadError == nil {
                        uploadService.uploadError = error.localizedDescription
                    }
                }
            }
        }
    }
}

