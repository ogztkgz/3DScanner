import SwiftUI

struct OrbitCompleteView: View {
    @ObservedObject var sessionManager: ObjectCaptureSessionManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
                
                Text("\(sessionManager.currentOrbit.displayName) Tamamlandı!")
                    .font(.title)
                    .fontWeight(.bold)
                
                if let nextOrbit = sessionManager.currentOrbit.next() {
                    VStack(spacing: 16) {
                        Text("Şimdi \(nextOrbit.displayName) için devam edin")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Text(nextOrbit.feedbackString(isObjectFlippable: sessionManager.isObjectFlippable))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    CreateButton(label: "Devam Et") {
                        sessionManager.beginNextOrbit()
                        dismiss()
                    }
                } else {
                    Text("Tüm aşamalar tamamlandı!")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
            }
            .padding()
            .navigationTitle("Aşama Tamamlandı")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                }
            }
        }
    }
}

