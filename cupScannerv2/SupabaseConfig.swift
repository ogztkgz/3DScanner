import Foundation
import Supabase

class SupabaseConfig {
    
    static let supabaseURL = "https://zdswozydhmrnvebjtzbk.supabase.co"
    
    static let supabaseKey = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inpkc3dvenlkaG1ybnZlYmp0emJrIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjMwNDYzMDEsImV4cCI6MjA3ODYyMjMwMX0.7aflnUieBEoW36T1F05WylPFNyDSKIt9UnQ0hGKI2_E" 
    
    static let bucketName = "cupscanner"
    
    static let localhostURL = "http://192.168.1.170:3000" 
    
    static var client: SupabaseClient {
        guard let url = URL(string: supabaseURL),
              !supabaseKey.isEmpty,
              supabaseKey != "YOUR_SUPABASE_ANON_KEY" else {
            fatalError("Supabase yapılandırması eksik!")
        }
        
        return SupabaseClient(supabaseURL: url, supabaseKey: supabaseKey)
    }
    
    static func getPublicURL(path: String) -> String {
        return "\(supabaseURL)/storage/v1/object/public/\(bucketName)/\(path)"
    }
}

