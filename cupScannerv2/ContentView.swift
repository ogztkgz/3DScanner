import SwiftUI

struct ContentView: View {
    @State private var showObjectCapture = false
    @State private var showSavedModels = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                
                Image(systemName: "cube.transparent")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
                    .foregroundStyle(.orange)
                    .padding(.top, 60)
                
                Text("Obje Tarayıcı")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Text("Objelerinizi tarayın ve 3D modellere dönüştürün")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Spacer()
                
                // Butonlar
                VStack(spacing: 16) {
                    
                    Button(action: {
                        showObjectCapture = true
                    }) {
                        HStack {
                            Image(systemName: "camera.fill")
                            Text("Tarama Başlat")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }

                    Button(action: {
                        showSavedModels = true
                    }) {
                        HStack {
                            Image(systemName: "cube.box.fill")
                            Text("Kayıtlı Modeller")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 60)
            }
            .navigationTitle("Ana Sayfa")
            .fullScreenCover(isPresented: $showObjectCapture) {
                CapturePrimaryView()
            }
            .sheet(isPresented: $showSavedModels) {
                SavedModelsView()
            }
        }
    }
}

#Preview {
    ContentView()
}
