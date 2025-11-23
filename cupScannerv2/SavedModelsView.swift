import SwiftUI
import RealityKit

struct SavedModelsView: View {
    @State private var savedModels: [SavedModel] = []
    @State private var selectedModel: SavedModel?
    @State private var showModelViewer = false
    @StateObject private var uploadService = ModelUploadService()
    @State private var showUploadSheet = false
    @State private var modelToUpload: SavedModel?
    @State private var showUploadSuccess = false
    @State private var showUploadError = false
    
    var body: some View {
        NavigationView {
            List {
                if savedModels.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "cube.box")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("Henüz kaydedilmiş model yok")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 100)
                } else {
                    ForEach(savedModels) { model in
                        HStack {
                            Button(action: {
                                selectedModel = model
                                showModelViewer = true
                            }) {
                                HStack {
                                    Image(systemName: "cube.transparent")
                                        .font(.title2)
                                        .foregroundColor(.orange)
                                    
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(model.name)
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                        
                                        Text(model.dateString)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.secondary)
                                }
                                .padding(.vertical, 8)
                            }
                            
                            Button(action: {
                                modelToUpload = model
                                showUploadSheet = true
                            }) {
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.orange)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .onDelete(perform: deleteModels)
                }
            }
            .navigationTitle("Kayıtlı Modeller")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                        .tint(.orange)
                }
            }
            .onAppear {
                loadSavedModels()
            }
            .sheet(isPresented: $showModelViewer) {
                if let model = selectedModel {
                    Model360ViewerView(model: model, uploadService: uploadService)
                }
            }
            .sheet(isPresented: $showUploadSheet) {
                if let model = modelToUpload {
                    ModelUploadView(uploadService: uploadService, modelURL: model.url) {
                        showUploadSuccess = true
                    }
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
                    Text("Model başarıyla yüklenemedi!")
                }
            }
            .alert("Yükleme Hatası", isPresented: $showUploadError) {
                Button("Tamam", role: .cancel) {
                    uploadService.uploadError = nil
                }
            } message: {
                if let error = uploadService.uploadError {
                    Text(error)
                } else {
                    Text("Bilinmeyen bir hata oluştu")
                }
            }
            .onChange(of: uploadService.uploadError) { oldValue, newValue in
                if newValue != nil && !uploadService.isUploading {
                    showUploadError = true
                }
            }
        }
    }
    
    func loadSavedModels() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let savedModelsDir = documentsPath.appendingPathComponent("SavedModels")
        
        guard let files = try? FileManager.default.contentsOfDirectory(at: savedModelsDir, includingPropertiesForKeys: [.creationDateKey], options: []) else {
            return
        }
        
        savedModels = files
            .filter { $0.pathExtension == "usdz" }
            .compactMap { url in
                guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
                      let creationDate = attributes[.creationDate] as? Date else {
                    return nil
                }
                
                return SavedModel(
                    id: url.lastPathComponent,
                    name: url.deletingPathExtension().lastPathComponent,
                    url: url,
                    date: creationDate
                )
            }
            .sorted { $0.date > $1.date }
    }
    
    func deleteModels(at offsets: IndexSet) {
        for index in offsets {
            let model = savedModels[index]
            try? FileManager.default.removeItem(at: model.url)
        }
        savedModels.remove(atOffsets: offsets)
    }
}

struct SavedModel: Identifiable {
    let id: String
    let name: String
    let url: URL
    let date: Date
    
    var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct Model360ViewerView: View {
    let model: SavedModel
    @StateObject var uploadService: ModelUploadService
    @Environment(\.dismiss) private var dismiss
    @State private var rotationY: Double = 0
    @State private var rotationX: Double = 0
    @State private var scale: CGFloat = 1.0
    @State private var lastDragX: CGFloat = 0
    @State private var lastDragY: CGFloat = 0
    @State private var showUploadSheet = false
    @State private var showUploadSuccess = false
    @State private var showUploadError = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Model360Viewer(modelURL: model.url, rotationY: $rotationY, rotationX: $rotationX, scale: $scale)
                    .ignoresSafeArea()
                
                VStack {
                    Spacer()
                    
                    VStack(spacing: 16) {
                        
                        Button(action: {
                            showUploadSheet = true
                        }) {
                            Label("Web'e Yükle", systemImage: "cloud.arrow.up")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.orange)
                                .cornerRadius(12)
                        }
                        .padding(.horizontal)
                        
                        Text("360° döndürmek için parmağınızı kaydırın\nYatay ve dikey döndürme desteklenir")
                            .font(.caption)
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(8)
                        
                        HStack(spacing: 20) {
                            Button(action: {
                                withAnimation {
                                    scale = max(0.5, scale - 0.2)
                                }
                            }) {
                                Image(systemName: "minus.magnifyingglass")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            
                            Text("\(Int(scale * 100))%")
                                .foregroundColor(.white)
                                .frame(width: 60)
                            
                            Button(action: {
                                withAnimation {
                                    scale = min(2.0, scale + 0.2)
                                }
                            }) {
                                Image(systemName: "plus.magnifyingglass")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding()
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                        }
                        .padding()
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(12)
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(model.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                    .tint(.orange)
                }
            }
            .sheet(isPresented: $showUploadSheet) {
                ModelUploadView(uploadService: uploadService, modelURL: model.url) {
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
                    Text("Model başarıyla yüklenemedi!")
                }
            }
            .alert("Yükleme Hatası", isPresented: $showUploadError) {
                Button("Tamam", role: .cancel) {
                    uploadService.uploadError = nil
                }
            } message: {
                if let error = uploadService.uploadError {
                    Text(error)
                } else {
                    Text("Bilinmeyen bir hata oluştu")
                }
            }
            .onChange(of: uploadService.uploadError) { oldValue, newValue in
                if newValue != nil && !uploadService.isUploading {
                    showUploadError = true
                }
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        // Horizontal döndürme (Y ekseni) - sağa-sola
                        let deltaX = value.translation.width - lastDragX
                        rotationY += Double(deltaX) * 0.01
                        lastDragX = value.translation.width
                        
                        // Vertical döndürme (X ekseni) - yukarı-aşağı
                        let deltaY = value.translation.height - lastDragY
                        rotationX += Double(deltaY) * 0.01
                        lastDragY = value.translation.height
                    }
                    .onEnded { _ in
                        lastDragX = 0
                        lastDragY = 0
                    }
            )
        }
    }
}
struct Model360Viewer: UIViewRepresentable {
    let modelURL: URL
    @Binding var rotationY: Double
    @Binding var rotationX: Double
    @Binding var scale: CGFloat
    
    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        arView.backgroundColor = .systemBackground
        
        Task {
            do {
                let modelEntity = try await Entity.load(contentsOf: modelURL)
                
                // World space'de anchor oluştur (kamera değil, dolayısıyla kamera ile birlikte hareket etmez)
                let anchor = AnchorEntity(.world(transform: simd_float4x4(
                    SIMD4<Float>(1, 0, 0, 0),
                    SIMD4<Float>(0, 1, 0, 0),
                    SIMD4<Float>(0, 0, 1, -1.5), // 1.5m önde
                    SIMD4<Float>(0, 0, 0, 1)
                )))
                
                modelEntity.scale = SIMD3<Float>(Float(scale), Float(scale), Float(scale))
                
                anchor.addChild(modelEntity)
                arView.scene.addAnchor(anchor)
                
                context.coordinator.modelEntity = modelEntity
                context.coordinator.anchor = anchor
            } catch {
                
            }
        }
        
        return arView
    }
    
    func updateUIView(_ uiView: ARView, context: Context) {
        
        if let modelEntity = context.coordinator.modelEntity {
            
            let rotationY = simd_quatf(angle: Float(self.rotationY), axis: SIMD3<Float>(0, 1, 0))
            let rotationX = simd_quatf(angle: Float(self.rotationX), axis: SIMD3<Float>(1, 0, 0))
            
            // Döndürmeleri birleştir
            let combinedRotation = rotationY * rotationX
            modelEntity.orientation = combinedRotation
            
            modelEntity.scale = SIMD3<Float>(Float(scale), Float(scale), Float(scale))
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator {
        var modelEntity: Entity?
        var anchor: AnchorEntity?
    }
}

