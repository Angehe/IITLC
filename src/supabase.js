import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.120.1/+esm'

const SUPABASE_URL = 'https://fzrkjveajlunyzxhvnif.supabase.co'
const SUPABASE_PUBLISHABLE_KEY = 'sb_publishable_jmzYmU_DTcob1Kh57ppgBg_x7wCJ5bh'

// This is a public browser key. Never place a service_role/secret key here.
export const supabase = createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY)
