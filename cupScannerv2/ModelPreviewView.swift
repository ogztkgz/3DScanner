import SwiftUI
import RealityKit

struct ModelPreviewView: View {
    let modelURL: URL
    @Environment(\.dismiss) private var dismiss
    @StateObject private var uploadService = ModelUploadService()
    @State private var showShareSheet = false
    @State private var showSaveSuccess = false
    @State private var showSaveError = false
    @State private var saveErrorMessage = ""
    @State private var showUploadSheet = false
    @State private var showUploadSuccess = false
    
    var body: some View {
        NavigationView {
            ZStack {
                // 3D Model Ön İzleme
                ModelViewer(modelURL: modelURL)
                    .ignoresSafeArea()
                
                VStack {
                    Spacer()

                    VStack(spacing: 12) {
                        HStack(spacing: 12) {
                            Button(action: {
                                showShareSheet = true
                            }) {
                                Label("Paylaş", systemImage: "square.and.arrow.up")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                            
                            Button(action: {
                                saveToPhotos()
                            }) {
                                Label("Kaydet", systemImage: "square.and.arrow.down")
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                            }
                        }
                        
                        Button(action: {
                            showUploadSheet = true
                        }) {
                            Label("Supabase'e Yükle", systemImage: "cloud.arrow.up")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("3D Model")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(items: [modelURL])
            }
            .alert("Başarılı", isPresented: $showSaveSuccess) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text("Model başarıyla kaydedildi!\n\nKonum: Uygulama > Documents > SavedModels\n\nAna sayfadaki 'Kayıtlı Modeller' butonundan görüntüleyebilirsiniz.")
            }
            .alert("Hata", isPresented: $showSaveError) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(saveErrorMessage)
            }
            .sheet(isPresented: $showUploadSheet) {
                ModelUploadView(uploadService: uploadService, modelURL: modelURL) {
                    showUploadSuccess = true
                }
            }
            .onChange(of: uploadService.uploadedModelURL) { oldValue, newValue in
                if newValue != nil && !uploadService.isUploading {
                    showUploadSuccess = true
                }
            }
            .alert("Yükleme Başarılı", isPresented: $showUploadSuccess) {
                Button("Tamam", role: .cancel) { }
                if let url = uploadService.uploadedModelURL {
                    Button("Web'de Aç") {
                        if let webURL = URL(string: url) {
                            UIApplication.shared.open(webURL)
                        }
                    }
                }
            } message: {
                if let url = uploadService.uploadedModelURL {
                    Text("Model başarıyla yüklendi!")
                } else {
                    Text("Model yüklenemedi!")
                }
            }
            .onChange(of: uploadService.uploadError) { oldValue, newValue in
                // Hata uploadService tarafından yönetiliyor
            }
        }
    }
    
    private func saveToPhotos() {

        
        Task { @MainActor in
            do {
                
                let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                let savedModelsDir = documentsPath.appendingPathComponent("SavedModels")

                try? FileManager.default.createDirectory(at: savedModelsDir, withIntermediateDirectories: true)

                let dateFormatter = DateFormatter()
                dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
                let fileName = "Model_\(dateFormatter.string(from: Date())).usdz"
                let destinationURL = savedModelsDir.appendingPathComponent(fileName)

                if FileManager.default.fileExists(atPath: destinationURL.path) {
                    try FileManager.default.removeItem(at: destinationURL)
                }
                try FileManager.default.copyItem(at: modelURL, to: destinationURL)

                showSaveSuccess = true

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showShareSheet = true
                }
            } catch {
                saveErrorMessage = "Dosya kaydedilemedi: \(error.localizedDescription)"
                showSaveError = true
            }
        }
    }
}

struct ModelViewer: UIViewRepresentable {
    let modelURL: URL
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        arView.backgroundColor = .systemBackground

        Task {
            do {
                let modelEntity = try await Entity.load(contentsOf: modelURL)
                
                // World space'de anchor oluştur (kamera değil)
                let anchor = AnchorEntity(.world(transform: simd_float4x4(
                    SIMD4<Float>(1, 0, 0, 0),
                    SIMD4<Float>(0, 1, 0, 0),
                    SIMD4<Float>(0, 0, 1, -1.5), // 1.5m önde
                    SIMD4<Float>(0, 0, 0, 1)
                )))

                modelEntity.scale = SIMD3<Float>(0.5, 0.5, 0.5)
                
                anchor.addChild(modelEntity)
                arView.scene.addAnchor(anchor)
            } catch {
                // Model yüklenirken hata
            }
        }
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {

    }
}

// Paylaşım Sayfası
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
   
    }
}

