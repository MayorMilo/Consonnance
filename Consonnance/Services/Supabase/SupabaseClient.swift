import Foundation
import Supabase

// Replace with your project values from supabase.com/dashboard
let supabaseURL = URL(string: "https://YOUR_PROJECT.supabase.co")!
let supabaseAnonKey = "YOUR_ANON_KEY"

let supabase = SupabaseClient(supabaseURL: supabaseURL, supabaseKey: supabaseAnonKey)
