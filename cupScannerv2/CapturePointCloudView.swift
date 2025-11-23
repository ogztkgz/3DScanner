import SwiftUI
import RealityKit

struct CapturePointCloudView: View {
    @ObservedObject var sessionManager: ObjectCaptureSessionManager
    let session: ObjectCaptureSession
    @State private var showReconstruction = false
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            
            ObjectCapturePointCloudView(session: session)
            
            VStack {
                //Üst Bar 
                HStack {
                    Button("İptal") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(8)
                    
                    Spacer()
                    
                    Text("Point Cloud")
                        .foregroundColor(.white)
                        .font(.headline)
                        .padding()
                        .background(Color.black.opacity(0.5))
                        .cornerRadius(8)
                    
                    Spacer()
                    
                    Color.clear
                        .frame(width: 60)
                }
                .padding()
                
                Spacer()
                
                if session.userCompletedScanPass {
                    VStack(spacing: 16) {
                        CreateButton(label: "Bitir ve İşle") {
                            showReconstruction = true
                        }
                    }
                    .padding(.bottom, 40)
                }
            }
        }
        .sheet(isPresented: $showReconstruction) {
            ReconstructionProgressView(sessionManager: sessionManager)
        }
    }
}

struct ReconstructionProgressView: View {
    @ObservedObject var sessionManager: ObjectCaptureSessionManager
    @Environment(\.dismiss) private var dismiss
    @State private var showModelPreview = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                if sessionManager.isProcessing {
                    VStack(spacing: 20) {
                        ProgressView(value: sessionManager.processingProgress)
                            .progressViewStyle(LinearProgressViewStyle())
                            .frame(height: 8)
                        
                        Text("3D Model Oluşturuluyor...")
                            .font(.headline)
                        
                        Text("\(Int(sessionManager.processingProgress * 100))%")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if !sessionManager.guidanceText.isEmpty {
                            Text(sessionManager.guidanceText)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        } else {
                            Text("Bu işlem birkaç dakika sürebilir")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()
                } else if sessionManager.generatedModelURL != nil {
                    VStack(spacing: 20) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                        
                        Text("Model Oluşturuldu!")
                            .font(.title)
                            .fontWeight(.bold)
                    }
                    .padding()
                } else if sessionManager.showError {
                    VStack(spacing: 20) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.red)
                        
                        Text("Hata Oluştu")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text(sessionManager.errorMessage)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding()
                } else {
                    VStack(spacing: 20) {
                        ProgressView()
                        Text("Başlatılıyor...")
                            .font(.headline)
                    }
                    .padding()
                }
            }
            .navigationTitle("İşleme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !sessionManager.isProcessing {
                        Button("Kapat") {
                            dismiss()
                            if sessionManager.generatedModelURL != nil {
                                showModelPreview = true
                            }
                        }
                    }
                }
            }
            .alert("Hata", isPresented: $sessionManager.showError) {
                Button("Tamam", role: .cancel) { }
            } message: {
                Text(sessionManager.errorMessage)
            }
            .sheet(isPresented: $showModelPreview) {
                if let modelURL = sessionManager.generatedModelURL {
                    ModelPreviewView(modelURL: modelURL)
                }
            }
        }
        .onAppear {
            if !sessionManager.isProcessing && sessionManager.generatedModelURL == nil {
                sessionManager.startReconstruction()
            }
        }
    }
}

