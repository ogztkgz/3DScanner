import SwiftUI
import RealityKit

struct CapturePrimaryView: View {
    @StateObject private var sessionManager = ObjectCaptureSessionManager()
    @StateObject private var sessionWrapper = ObjectCaptureSessionWrapper()
    @Environment(\.dismiss) private var dismiss
    @State private var showModelPreview = false
    @State private var orbitCompleteTask: Task<Void, Never>?
    
    var body: some View {
        ZStack {
           
            if sessionManager.isThirdOrbitCompleted && sessionManager.currentOrbit == .orbit3 {
                CapturePointCloudView(sessionManager: sessionManager, session: sessionWrapper.session)
            } else {
                ZStack {
                    
                    ObjectCaptureView(session: sessionWrapper.session)
                        .ignoresSafeArea(.all)
                    
                    VStack {
                    
                    HStack {
                    Button("İptal") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(8)
                    
                    Spacer()
                    
                    VStack(spacing: 4) {
                        Text("Obje Tarama")
                            .foregroundColor(.white)
                            .font(.headline)
                        Text(sessionManager.currentOrbit.displayName)
                            .foregroundColor(.white)
                            .font(.caption)
                    }
                    .padding()
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(8)
                    
                    Spacer()
                    
                    Color.clear
                        .frame(width: 60)
                }
                .padding()
                
                Spacer()

                VStack(spacing: 16) {
                    
                    if case .ready = sessionWrapper.session.state {
                        CreateButton(label: "Devam Et") {
                            sessionWrapper.session.startDetecting()
                        }
                    }

                    else if case .detecting = sessionWrapper.session.state {
                        CreateButton(label: "Tarama Başlat") {
                            sessionWrapper.session.startCapturing()
                        }
                    }
                    
                    else if case .capturing = sessionWrapper.session.state {
                        VStack(spacing: 12) {
                            Text(sessionManager.currentOrbit.feedbackString(isObjectFlippable: sessionManager.isObjectFlippable))
                                .foregroundColor(.white)
                                .font(.subheadline)
                                .multilineTextAlignment(.center)
                                .padding()
                                .background(Color.black.opacity(0.6))
                                .cornerRadius(12)
                            
                            // Orbit İlerleme Göstergesi
                            HStack(spacing: 8) {
                                ForEach(ObjectCaptureSessionManager.Orbit.allCases, id: \.rawValue) { orbit in
                                    Circle()
                                        .fill(orbit <= sessionManager.currentOrbit ? Color.orange : Color.gray.opacity(0.5))
                                        .frame(width: 10, height: 10)
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                    
                }
                .padding(.bottom, 40)
                    }
                }
            }
        }
        .task {
            // View tam yüklendiğinden emin olmak için küçük bir gecikme (aksi halde crash hatası alıyordum)
            try? await Task.sleep(nanoseconds: 300_000_000)
            
            // Session manager'ı session wrapper'ın session'ı ile başlat
            sessionManager.setSession(sessionWrapper.session)

            sessionManager.startSession()

            orbitCompleteTask = Task {
                for await userCompletedScanPass in sessionWrapper.session.userCompletedScanPassUpdates where userCompletedScanPass {
                    await MainActor.run {
                        // Sadece tarama devam ediyorsa işle
                        guard case .capturing = sessionWrapper.session.state else {
                            return
                        }
                        
                        if sessionManager.currentOrbit == .orbit3 {
                            
                            sessionManager.markThirdOrbitCompleted()
                        } else {
                           
                            sessionManager.showOrbitCompleteSheet = true
                        }
                    }
                }
            }
        }
        .onDisappear {
            orbitCompleteTask?.cancel()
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
        .sheet(isPresented: $sessionManager.showOrbitCompleteSheet) {
            OrbitCompleteView(sessionManager: sessionManager)
        }
        .onChange(of: sessionManager.generatedModelURL) { oldValue, newValue in
            if newValue != nil {
                showModelPreview = true
            }
        }
    }
}

struct CreateButton: View {
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.orange)
                .cornerRadius(12)
        }
        .padding(.horizontal, 40)
    }
}

